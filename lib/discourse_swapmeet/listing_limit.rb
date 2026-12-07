# frozen_string_literal: true

module DiscourseSwapmeet
  module ListingLimit
    def self.active_count(user)
      SwapmeetListing
        .active
        .joins(:topic)
        .where(topics: { user_id: user.id, deleted_at: nil })
        .count
    end

    def self.exceeded?(user)
      max = SiteSetting.swapmeet_max_active_listings
      return false if max.zero? || user.staff?
      active_count(user) >= max
    end

    def self.check!(user)
      return if !exceeded?(user)
      raise ListingLifecycle::Error,
            I18n.t(
              "swapmeet.errors.too_many_listings",
              count: SiteSetting.swapmeet_max_active_listings,
            )
    end
  end
end
