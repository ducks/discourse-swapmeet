# frozen_string_literal: true

module Jobs
  class SwapmeetSavedSearchDigest < ::Jobs::Scheduled
    every 1.day

    def execute(_args)
      return if !SiteSetting.swapmeet_enabled || !SiteSetting.swapmeet_saved_search_digest

      User
        .where(id: DiscourseSwapmeet::SavedSearchDigest.user_ids)
        .includes(:user_option)
        .find_each do |user|
          DiscourseSwapmeet::SavedSearchDigest.deliver(user)
        rescue StandardError => e
          Discourse.warn_exception(
            e,
            message: "Failed to send swapmeet saved search digest",
            env: {
              user_id: user.id,
            },
          )
        end
    end
  end
end
