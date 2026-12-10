# frozen_string_literal: true

module DiscourseSwapmeet
  # Tells users whose saved searches match a newly posted listing. One
  # notification per user however many of their searches match.
  module SavedSearchNotifier
    MESSAGE = "swapmeet.saved_search_match"

    def self.notify(listing)
      topic = listing.topic
      return if topic.nil? || listing.status != "active"

      seller_id = topic.user_id
      user_ids = SwapmeetSavedSearch.matching(listing).distinct.pluck(:user_id)
      return if user_ids.empty?

      muted =
        MutedUser.where(user_id: user_ids, muted_user_id: seller_id).pluck(:user_id) +
          IgnoredUser.where(user_id: user_ids, ignored_user_id: seller_id).pluck(:user_id)
      already =
        Notification
          .where(
            user_id: user_ids,
            topic_id: topic.id,
            notification_type: Notification.types[:custom],
          )
          .where("data::jsonb ->> 'message' = ?", MESSAGE)
          .pluck(:user_id)

      User
        .where(id: user_ids - muted - already)
        .find_each do |user|
          next if user.suspended? || !Guardian.new(user).can_see?(topic)

          Notification.create!(
            notification_type: Notification.types[:custom],
            user_id: user.id,
            topic_id: topic.id,
            post_number: 1,
            data: {
              message: MESSAGE,
              title: "swapmeet.saved_search_match_title",
              display_username: topic.user&.username,
              topic_title: topic.title,
            }.to_json,
          )
        end
    end
  end
end
