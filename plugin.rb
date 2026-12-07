# frozen_string_literal: true

# name: discourse-swapmeet
# about: Local classifieds on Discourse: listings with price, area, and a sold/expired lifecycle.
# version: 20261207
# authors: Jake Goldsborough
# url: https://github.com/ducks/discourse-swapmeet

enabled_site_setting :swapmeet_enabled

register_asset "stylesheets/swapmeet.scss"

module ::DiscourseSwapmeet
  PLUGIN_NAME = "discourse-swapmeet"

  # A configured category or any direct subcategory of one, so sections
  # like "for sale" and "housing" can live under a single parent.
  def self.listing_category?(category_id)
    return false if category_id.blank?

    configured = SiteSetting.swapmeet_categories_map
    return false if configured.empty?
    return true if configured.include?(category_id)

    parent_id = Category.where(id: category_id).pick(:parent_category_id)
    parent_id.present? && configured.include?(parent_id)
  end

  def self.areas
    SiteSetting.swapmeet_areas.split("|").map(&:strip).reject(&:empty?)
  end
end

require_relative "lib/discourse_swapmeet/engine"

after_initialize do
  require_relative "app/models/swapmeet_listing"
  require_relative "app/serializers/swapmeet_listing_serializer"
  require_relative "lib/discourse_swapmeet/listing_params"
  require_relative "lib/discourse_swapmeet/listing_writer"

  reloadable_patch { Topic.has_one :swapmeet_listing }

  add_permitted_post_create_param(:swapmeet_price)
  add_permitted_post_create_param(:swapmeet_area)

  on(:after_validate_topic) do |topic, creator|
    next unless DiscourseSwapmeet.listing_category?(topic.category_id)

    params = DiscourseSwapmeet::ListingParams.new(creator.opts, creating: true)
    params.errors.each { |error| topic.errors.add(:base, error) }
  end

  on(:topic_created) do |topic, opts, _user|
    next unless DiscourseSwapmeet.listing_category?(topic.category_id)

    DiscourseSwapmeet::ListingWriter.create!(
      topic,
      DiscourseSwapmeet::ListingParams.new(opts, creating: true),
    )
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

  register_topic_preloader_associations(:swapmeet_listing) { SiteSetting.swapmeet_enabled }

  %i[topic_view topic_list_item].each do |serializer|
    add_to_serializer(
      serializer,
      :swapmeet_listing,
      include_condition: -> do
        (serializer == :topic_view ? object.topic : object).swapmeet_listing.present?
      end,
    ) do
      topic = serializer == :topic_view ? object.topic : object
      SwapmeetListingSerializer.new(topic.swapmeet_listing, root: false).as_json
    end
  end
end
