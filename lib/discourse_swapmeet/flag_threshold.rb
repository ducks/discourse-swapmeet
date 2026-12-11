# frozen_string_literal: true

module DiscourseSwapmeet
  # Hides a listing once enough different users have flagged it, on top of
  # core's score-based auto-hide. Hiding the first post unlists the topic and
  # messages the seller; a moderator disagreeing with the flags restores it.
  module FlagThreshold
    def self.check(post)
      threshold = SiteSetting.swapmeet_flags_to_hide
      return false if threshold.zero?
      return false if post.nil? || post.hidden? || !post.is_first_post?
      return false if post.user.nil? || post.user.staff?

      topic = post.topic
      return false if topic.nil? || !SwapmeetListing.exists?(topic_id: topic.id)

      return false if flagger_count(post) < threshold

      post.hide!(latest_flag_type_id(post))
      true
    end

    def self.pending_flags(post)
      PostAction.active.where(
        post_id: post.id,
        post_action_type_id: PostActionType.auto_action_flag_types.values,
      )
    end

    def self.flagger_count(post)
      pending_flags(post).distinct.count(:user_id)
    end

    def self.latest_flag_type_id(post)
      pending_flags(post).order(created_at: :desc).pick(:post_action_type_id)
    end
  end
end
