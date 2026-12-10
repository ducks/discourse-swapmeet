# frozen_string_literal: true

module DiscourseSwapmeet
  # Daily email of saved search matches the user hasn't seen on the site:
  # unread match notifications since the last digest (or the last day), for
  # listings that are still active.
  module SavedSearchDigest
    UNSUBSCRIBE_TYPE = "swapmeet_digest"
    MAX_LISTINGS = 20
    WINDOW = 1.day

    def self.pending_notifications
      Notification
        .where(notification_type: Notification.types[:custom], read: false)
        .where("data::jsonb ->> 'message' = ?", SavedSearchNotifier::MESSAGE)
        .where("created_at > ?", WINDOW.ago)
    end

    def self.user_ids
      pending_notifications.distinct.pluck(:user_id)
    end

    # Returns true when an email was sent.
    def self.deliver(user)
      return false if !eligible?(user)

      preference = SwapmeetDigestPreference.find_or_initialize_by(user_id: user.id)
      since = [preference.last_sent_at, WINDOW.ago].compact.max
      topic_ids =
        pending_notifications
          .where(user_id: user.id)
          .where("created_at > ?", since)
          .order(:created_at)
          .pluck(:topic_id)
          .uniq

      guardian = Guardian.new(user)
      topics =
        Topic
          .where(id: topic_ids)
          .joins(:swapmeet_listing)
          .where(swapmeet_listings: { status: "active" })
          .includes(:swapmeet_listing)
          .select { |topic| guardian.can_see?(topic) }
      return false if topics.empty?

      key = UnsubscribeKey.create_key_for(user, UNSUBSCRIBE_TYPE)
      message =
        SwapmeetMailer.saved_search_digest(
          user,
          listing_lines: listing_lines(topics.first(MAX_LISTINGS), topics.size),
          count: topics.size,
          unsubscribe_url: "#{Discourse.base_url}/email/unsubscribe/#{key}",
        )
      Email::Sender.new(message, :swapmeet_saved_search_digest).send
      preference.update!(last_sent_at: Time.zone.now)
      true
    end

    def self.eligible?(user)
      return false if !user.active? || user.suspended? || user.staged? || user.email.blank?
      return false if user.user_option&.email_level == UserOption.email_level_types[:never]
      SwapmeetDigestPreference.enabled_for?(user)
    end

    def self.listing_lines(topics, total)
      lines =
        topics.map do |topic|
          listing = topic.swapmeet_listing
          details = [price_label(listing), listing.area.presence].compact.join(" · ")
          url = "#{Discourse.base_url}#{topic.relative_url}"
          line = "- [#{escape(topic.title)}](#{url})"
          details.empty? ? line : "#{line} - #{escape(details)}"
        end
      if total > topics.size
        lines << I18n.t("swapmeet_mailer.saved_search_digest.more", count: total - topics.size)
      end
      lines.join("\n")
    end

    def self.price_label(listing)
      return nil if listing.price_cents.nil?
      return I18n.t("swapmeet.free") if listing.price_cents.zero?
      "#{DiscourseSwapmeet.format_price(listing.price_cents)} #{listing.currency}"
    end

    def self.escape(text)
      text.gsub(/([\\\[\]*_`<>])/) { "\\#{$1}" }
    end
  end
end
