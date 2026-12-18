# frozen_string_literal: true

RSpec.describe DiscourseSwapmeet::GuardianExtension do
  fab!(:seller) { Fabricate(:user, refresh_auto_groups: true) }
  fab!(:buyer) { Fabricate(:user, refresh_auto_groups: true) }
  fab!(:moderator)
  fab!(:category)
  fab!(:topic) { Fabricate(:topic, user: seller, category:) }
  fab!(:first_post) { Fabricate(:post, topic:, user: seller) }
  fab!(:listing) { SwapmeetListing.create!(topic:, currency: "USD", expires_at: 30.days.from_now) }

  before { SiteSetting.swapmeet_categories = category.id.to_s }

  def can_reply?(user, on: topic)
    Guardian.new(user).can_create?(Post, on)
  end

  it "leaves replies to core by default" do
    expect(can_reply?(buyer)).to eq(true)
    expect(can_reply?(seller)).to eq(true)
  end

  context "with public replies off" do
    before { SiteSetting.swapmeet_public_replies = false }

    it "lets only staff reply in a listing" do
      expect(can_reply?(buyer)).to eq(false)
      expect(can_reply?(seller)).to eq(false)
      expect(can_reply?(moderator)).to eq(true)
    end

    it "still lets the seller edit the listing" do
      expect(Guardian.new(seller).can_edit?(first_post)).to eq(true)
    end

    it "leaves topics without a listing alone" do
      other = Fabricate(:topic, category:)
      expect(can_reply?(buyer, on: other)).to eq(true)
    end

    it "refuses a reply through PostCreator" do
      creator = PostCreator.new(buyer, topic_id: topic.id, raw: "Is this still available?")

      expect(creator.create).to be_nil
      expect(creator.errors).to be_present
      expect(topic.posts.count).to eq(1)
    end

    it "sends can_create_post false with the topic, which hides the reply buttons" do
      view = TopicView.new(topic.id, buyer)
      json = TopicViewSerializer.new(view, scope: Guardian.new(buyer), root: false).as_json

      expect(json[:details][:can_create_post]).to be_falsey
    end
  end

  context "with public replies off for some categories" do
    fab!(:jobs) do
      SiteSetting.max_category_nesting = 3
      Fabricate(:category, parent_category: category)
    end
    fab!(:office) { Fabricate(:category, parent_category: jobs) }
    fab!(:job) { Fabricate(:topic, user: seller, category: office) }
    fab!(:job_listing) do
      SwapmeetListing.create!(topic: job, currency: "USD", expires_at: 30.days.from_now)
    end

    before { SiteSetting.swapmeet_private_reply_categories = jobs.id.to_s }

    it "closes replies in those categories and below, staff aside" do
      expect(can_reply?(buyer, on: job)).to eq(false)
      expect(can_reply?(seller, on: job)).to eq(false)
      expect(can_reply?(moderator, on: job)).to eq(true)
    end

    it "keeps replies open elsewhere" do
      expect(can_reply?(buyer)).to eq(true)
    end

    it "leaves plain topics in those categories alone" do
      other = Fabricate(:topic, category: office)
      expect(can_reply?(buyer, on: other)).to eq(true)
    end

    it "yields to the global switch" do
      SiteSetting.swapmeet_public_replies = false
      expect(can_reply?(buyer)).to eq(false)
    end
  end
end
