# frozen_string_literal: true

module DiscourseSwapmeet
  # Creates or updates the listing row for a topic. Callers validate params
  # first; this only persists.
  module ListingWriter
    def self.create!(topic, params)
      SwapmeetListing.create!(
        topic: topic,
        currency: SiteSetting.swapmeet_currency,
        expires_at: SiteSetting.swapmeet_listing_days.days.from_now,
        **params.attributes,
      )
    end

    def self.update!(topic, params)
      listing = SwapmeetListing.find_by(topic_id: topic.id)
      return create!(topic, params) if listing.nil?

      listing.update!(params.attributes)
      listing
    end
  end
end
