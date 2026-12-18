# frozen_string_literal: true

# name: discourse-swapmeet
# about: Local classifieds on Discourse: listings with price, area, and a sold/expired lifecycle.
# version: 20261212
# authors: Jake Goldsborough
# url: https://github.com/ducks/discourse-swapmeet

enabled_site_setting :swapmeet_enabled

register_asset "stylesheets/swapmeet.scss"

module ::DiscourseSwapmeet
  PLUGIN_NAME = "discourse-swapmeet"

  # A configured category or any category below one, so sections like
  # "for sale" and subsections like "furniture" can live under a single
  # parent.
  def self.listing_category?(category_id)
    return false if category_id.blank?

    configured = SiteSetting.swapmeet_categories_map
    return false if configured.empty?

    category_lineage(category_id).any? { |id| configured.include?(id) }
  end

  # The category and its ancestors, nearest first. Core nests at most three
  # levels, so this is at most three ids.
  def self.category_lineage(category_id)
    ids = []
    id = category_id
    while id.present? && !ids.include?(id) && ids.size < 3
      ids << id
      id = Category.where(id: id).pick(:parent_category_id)
    end
    ids
  end

  # Whether anyone may reply publicly in this category's listings: off
  # everywhere with swapmeet_public_replies, or per category (and below) with
  # swapmeet_private_reply_categories.
  def self.public_replies?(category_id)
    return false if !SiteSetting.swapmeet_public_replies

    private_ids = SiteSetting.swapmeet_private_reply_categories_map
    private_ids.empty? || (category_lineage(category_id) & private_ids).empty?
  end

  # Amount in the form the composer and filters accept back: "40" or "40.50".
  def self.format_price(price_cents)
    return nil if price_cents.nil?
    dollars, cents = price_cents.divmod(100)
    cents.zero? ? dollars.to_s : format("%d.%02d", dollars, cents)
  end

  def self.areas
    SiteSetting.swapmeet_areas.split("|").map(&:strip).reject(&:empty?)
  end

  def self.can_manage?(guardian, topic)
    return false if guardian.anonymous?
    guardian.user.id == topic.user_id || guardian.can_moderate?(topic)
  end

  # Listing JSON plus the viewer's permissions, for the topic page and the
  # lifecycle endpoints.
  def self.serialize_listing(listing, guardian)
    serialize_list_item(listing, listing.topic, guardian).merge(
      can_contact_seller: can_contact_seller?(guardian, listing),
    )
  end

  # Topic list rows get the manage permissions too, so a seller's listings
  # page can offer sold/renew inline. The PM check is left out: it loads the
  # seller's options per row.
  def self.serialize_list_item(listing, topic, guardian)
    json = SwapmeetListingSerializer.new(listing, root: false).as_json
    can_manage = can_manage?(guardian, topic)
    renewable_at = ListingLifecycle.renewable_at(listing)
    json.merge(
      can_mark_sold: can_manage && listing.status != "sold",
      can_renew:
        can_manage &&
          (listing.status != "active" || (Time.zone.now >= renewable_at && !topic.closed?)),
      renewable_at: listing.status == "active" ? renewable_at : nil,
    )
  end

  def self.can_contact_seller?(guardian, listing)
    topic = listing.topic
    seller = topic.user
    return false if !guardian.authenticated? || seller.nil?
    return false if guardian.user.id == seller.id
    return false if listing.status != "active" || topic.closed? || !topic.visible?
    guardian.can_send_private_message?(seller)
  end
end

require_relative "lib/discourse_swapmeet/engine"

# Offers /swapmeet as a choice for core's default_homepage setting. The
# page is rendered client-side, so crawlers keep the regular homepage.
register_homepage(
  "swapmeet",
  name: "swapmeet.homepage_option",
  path: "/swapmeet",
  route: "discourse_swapmeet/sections#show",
  anonymous: true,
  enabled: -> { SiteSetting.swapmeet_enabled && SiteSetting.swapmeet_categories_map.any? },
  available: ->(guardian:, request:) { !CrawlerDetection.crawler_layout_request?(request) },
)

after_initialize do
  register_seedfu_fixtures(File.expand_path("db/fixtures", __dir__))

  require_relative "app/models/swapmeet_listing"
  require_relative "app/serializers/swapmeet_listing_serializer"
  require_relative "lib/discourse_swapmeet/listing_params"
  require_relative "lib/discourse_swapmeet/listing_writer"
  require_relative "lib/discourse_swapmeet/listing_lifecycle"
  require_relative "lib/discourse_swapmeet/listing_limit"
  require_relative "lib/discourse_swapmeet/listing_filter"
  require_relative "lib/discourse_swapmeet/saved_search_notifier"
  require_relative "app/models/swapmeet_saved_search"
  require_relative "app/serializers/swapmeet_saved_search_serializer"
  require_relative "app/controllers/discourse_swapmeet/listings_controller"
  require_relative "app/controllers/discourse_swapmeet/saved_searches_controller"
  require_relative "lib/discourse_swapmeet/section_index"
  require_relative "app/controllers/discourse_swapmeet/sections_controller"
  require_relative "app/jobs/regular/swapmeet_notify_saved_searches"
  require_relative "app/models/swapmeet_digest_preference"
  require_relative "app/mailers/swapmeet_mailer"
  require_relative "lib/discourse_swapmeet/saved_search_digest"
  require_relative "lib/email_controller_helper/swapmeet_digest_unsubscriber"
  require_relative "app/jobs/scheduled/swapmeet_saved_search_digest"
  require_relative "lib/discourse_swapmeet/prohibited_flag"
  require_relative "lib/discourse_swapmeet/flag_threshold"
  require_relative "app/jobs/regular/swapmeet_check_listing_flags"
  require_relative "lib/discourse_swapmeet/guardian_extension"

  register_email_unsubscriber(
    DiscourseSwapmeet::SavedSearchDigest::UNSUBSCRIBE_TYPE,
    EmailControllerHelper::SwapmeetDigestUnsubscriber,
  )
  require_relative "app/jobs/scheduled/swapmeet_expire_listings"

  reloadable_patch { Topic.has_one :swapmeet_listing }
  reloadable_patch { Guardian.prepend(DiscourseSwapmeet::GuardianExtension) }

  add_permitted_post_create_param(:swapmeet_price)
  add_permitted_post_create_param(:swapmeet_area)

  on(:after_validate_topic) do |topic, creator|
    next unless DiscourseSwapmeet.listing_category?(topic.category_id)

    params = DiscourseSwapmeet::ListingParams.new(creator.opts, creating: true)
    params.errors.each { |error| topic.errors.add(:base, error) }
    if topic.user && DiscourseSwapmeet::ListingLimit.exceeded?(topic.user)
      topic.errors.add(
        :base,
        I18n.t(
          "swapmeet.errors.too_many_listings",
          count: SiteSetting.swapmeet_max_active_listings,
        ),
      )
    end
  end

  on(:topic_created) do |topic, opts, _user|
    next unless DiscourseSwapmeet.listing_category?(topic.category_id)

    DiscourseSwapmeet::ListingWriter.create!(
      topic,
      DiscourseSwapmeet::ListingParams.new(opts, creating: true),
    )
    Jobs.enqueue(:swapmeet_notify_saved_searches, topic_id: topic.id)
  end

  # Edits go through PostRevisor so changes land in the post's revision
  # history like title and category changes do.
  %i[swapmeet_price swapmeet_area].each do |field|
    PostRevisor.track_topic_field(field) do |tc, value|
      next unless DiscourseSwapmeet.listing_category?(tc.topic.category_id)

      params = DiscourseSwapmeet::ListingParams.new({ field => value })
      if !params.valid?
        params.errors.each { |error| tc.topic.errors.add(:base, error) }
        tc.check_result(false)
        next
      end

      column = params.attributes.keys.first
      previous = tc.topic.swapmeet_listing&.public_send(column)
      next if previous == params.attributes[column]

      tc.record_change(field.to_s, previous, params.attributes[column])
      DiscourseSwapmeet::ListingWriter.update!(tc.topic, params)
    end
  end

  # add_custom_filter both whitelists a list param and runs a block for every
  # list. All params are handled together in the first block.
  DiscourseSwapmeet::ListingFilter::PARAMS.each_with_index do |param, index|
    TopicQuery.add_custom_filter(param) do |results, topic_query|
      if index.zero? && SiteSetting.swapmeet_enabled
        DiscourseSwapmeet::ListingFilter.apply(results, topic_query)
      else
        results
      end
    end
  end

  register_modifier(:topic_query_apply_ordering_result) do |result, order, direction, _opts, _tq|
    DiscourseSwapmeet::ListingFilter.order(result, order, direction)
  end

  on(:flag_created) do |post_action, _creator|
    next if !SiteSetting.swapmeet_enabled
    next if SiteSetting.swapmeet_flags_to_hide.zero?

    # PostActionCreator fires this before its own auto-hide on the same post;
    # the delay keeps the two from racing.
    Jobs.enqueue_in(5.seconds, :swapmeet_check_listing_flags, post_id: post_action.post_id)
  end

  add_to_serializer(:site, :swapmeet_prohibited_flag_id) { DiscourseSwapmeet::ProhibitedFlag.id }

  register_topic_preloader_associations(:swapmeet_listing) { SiteSetting.swapmeet_enabled }

  add_to_serializer(
    :topic_view,
    :swapmeet_listing,
    include_condition: -> { object.topic.swapmeet_listing.present? },
  ) { DiscourseSwapmeet.serialize_listing(object.topic.swapmeet_listing, scope) }

  add_to_serializer(
    :topic_list_item,
    :swapmeet_listing,
    include_condition: -> { object.swapmeet_listing.present? },
  ) { DiscourseSwapmeet.serialize_list_item(object.swapmeet_listing, object, scope) }
end
