# frozen_string_literal: true

RSpec.describe DiscourseSwapmeet do
  describe ".can_contact_seller?" do
    fab!(:seller) { Fabricate(:user, refresh_auto_groups: true) }
    fab!(:buyer) { Fabricate(:user, refresh_auto_groups: true) }
    fab!(:topic) { Fabricate(:topic, user: seller) }
    fab!(:listing) do
      SwapmeetListing.create!(topic:, currency: "USD", expires_at: 30.days.from_now)
    end

    def can_contact?(user)
      DiscourseSwapmeet.can_contact_seller?(Guardian.new(user), listing.reload)
    end

    it "lets another user message the seller about an active listing" do
      expect(can_contact?(buyer)).to eq(true)
    end

    it "is false for anonymous visitors and the seller" do
      expect(can_contact?(nil)).to eq(false)
      expect(can_contact?(seller)).to eq(false)
    end

    it "is false once the listing is sold or expired" do
      listing.update!(status: "sold")
      expect(can_contact?(buyer)).to eq(false)
      listing.update!(status: "expired")
      expect(can_contact?(buyer)).to eq(false)
    end

    it "is false when a moderator has closed the topic" do
      topic.update!(closed: true)
      expect(can_contact?(buyer)).to eq(false)
    end

    it "respects the seller's private message preference" do
      seller.user_option.update!(allow_private_messages: false)
      expect(can_contact?(buyer)).to eq(false)
    end

    it "respects who may send private messages" do
      SiteSetting.personal_message_enabled_groups = Group::AUTO_GROUPS[:staff]
      expect(can_contact?(buyer)).to eq(false)
    end
  end
end
