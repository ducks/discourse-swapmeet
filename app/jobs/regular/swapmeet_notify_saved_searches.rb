# frozen_string_literal: true

module Jobs
  class SwapmeetNotifySavedSearches < ::Jobs::Base
    def execute(args)
      return if !SiteSetting.swapmeet_enabled

      listing = SwapmeetListing.includes(topic: :category).find_by(topic_id: args[:topic_id])
      return if listing.nil?

      DiscourseSwapmeet::SavedSearchNotifier.notify(listing)
    end
  end
end
