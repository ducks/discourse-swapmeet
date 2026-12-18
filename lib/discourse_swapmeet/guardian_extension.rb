# frozen_string_literal: true

module DiscourseSwapmeet
  # Where public replies are off (DiscourseSwapmeet.public_replies?), only
  # staff can reply in a listing topic; buyers use "Reply to seller". Core
  # serializes this check as the topic's can_create_post, which also hides
  # the reply buttons. Editing goes through can_create_post?, so the seller
  # can still edit the listing.
  module GuardianExtension
    def can_create_post_on_topic?(topic)
      return false if listing_replies_closed?(topic)
      super
    end

    private

    def listing_replies_closed?(topic)
      return false if topic.blank? || is_staff?
      return false if DiscourseSwapmeet.public_replies?(topic.category_id)
      SwapmeetListing.exists?(topic_id: topic.id)
    end
  end
end
