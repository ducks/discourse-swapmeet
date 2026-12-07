# frozen_string_literal: true

module Jobs
  class SwapmeetExpireListings < ::Jobs::Scheduled
    every 1.hour

    def execute(_args)
      return if !SiteSetting.swapmeet_enabled

      SwapmeetListing
        .active
        .where("expires_at <= ?", Time.zone.now)
        .includes(:topic)
        .find_each do |listing|
          next if listing.topic.nil?
          DiscourseSwapmeet::ListingLifecycle.new(listing, Discourse.system_user).expire!
        rescue => e
          Discourse.warn_exception(
            e,
            message: "swapmeet: failed to expire listing",
            env: {
              listing_id: listing.id,
            },
          )
        end
    end
  end
end
