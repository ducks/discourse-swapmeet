# frozen_string_literal: true

RSpec.describe "Swapmeet listing authoring" do
  fab!(:user) { Fabricate(:user, refresh_auto_groups: true) }
  fab!(:swapmeet) { Fabricate(:category, name: "Swapmeet") }
  fab!(:for_sale) { Fabricate(:category, name: "For sale", parent_category: swapmeet) }
  fab!(:other, :category)

  before do
    SiteSetting.swapmeet_categories = swapmeet.id.to_s
    SiteSetting.swapmeet_currency = "EUR"
    SiteSetting.swapmeet_listing_days = 14
  end

  def create_topic(category:, **params)
    PostCreator.create(
      user,
      title: "Mid-century walnut dresser",
      raw: "Six drawers, some scratches on top, pickup only.",
      category: category.id,
      **params,
    )
  end

  describe "creating" do
    it "creates a listing for topics in a configured category's subcategory" do
      post = create_topic(category: for_sale, swapmeet_price: "250", swapmeet_area: "Eastside")

      listing = SwapmeetListing.find_by(topic_id: post.topic_id)
      expect(listing).to have_attributes(
        price_cents: 25_000,
        currency: "EUR",
        area: "Eastside",
        status: "active",
        expires_at: be_within(1.second).of(14.days.from_now),
      )
    end

    it "creates a listing for topics in a subsection below a section" do
      SiteSetting.max_category_nesting = 3
      furniture = Fabricate(:category, name: "Furniture", parent_category: for_sale)

      post = create_topic(category: furniture, swapmeet_price: "250")

      expect(SwapmeetListing.find_by(topic_id: post.topic_id)).to be_present
    end

    it "notifies matching saved searches once the listing exists" do
      buyer = Fabricate(:user)
      SwapmeetSavedSearch.create!(user: buyer, category: swapmeet, max_price_cents: 30_000)

      Jobs.run_immediately!
      post = create_topic(category: for_sale, swapmeet_price: "250")

      expect(
        Notification.where(
          user: buyer,
          topic_id: post.topic_id,
          notification_type: Notification.types[:custom],
        ),
      ).to exist
    end

    it "creates a listing without a price" do
      post = create_topic(category: swapmeet)
      expect(SwapmeetListing.find_by(topic_id: post.topic_id).price_cents).to be_nil
    end

    it "ignores topics outside swapmeet categories" do
      post = create_topic(category: other, swapmeet_price: "250")
      expect(post).to be_persisted
      expect(SwapmeetListing.exists?(topic_id: post.topic_id)).to eq(false)
    end

    it "rejects an invalid price without creating the topic" do
      creator =
        PostCreator.new(
          user,
          title: "Mid-century walnut dresser",
          raw: "Six drawers, some scratches on top, pickup only.",
          category: for_sale.id,
          swapmeet_price: "cheap",
        )
      expect(creator.create).to be_nil
      expect(creator.errors.full_messages).to include(I18n.t("swapmeet.errors.invalid_price"))
      expect(SwapmeetListing.count).to eq(0)
    end

    it "requires an area when areas are configured" do
      SiteSetting.swapmeet_areas = "Eastside|Westside"
      creator =
        PostCreator.new(
          user,
          title: "Mid-century walnut dresser",
          raw: "Six drawers, some scratches on top, pickup only.",
          category: for_sale.id,
        )
      expect(creator.create).to be_nil
      expect(creator.errors.full_messages).to include(I18n.t("swapmeet.errors.area_required"))
    end

    it "enforces the active listing cap for non-staff" do
      SiteSetting.swapmeet_max_active_listings = 1
      create_topic(category: for_sale)

      creator =
        PostCreator.new(
          user,
          title: "Second listing for the cap check",
          raw: "Another thing for sale, priced to move quickly.",
          category: for_sale.id,
        )
      expect(creator.create).to be_nil
      expect(creator.errors.full_messages).to include(
        I18n.t("swapmeet.errors.too_many_listings", count: 1),
      )
    end
  end

  describe "editing" do
    let(:post) do
      create_topic(category: for_sale, swapmeet_price: "250", swapmeet_area: "Eastside")
    end

    it "updates the listing and records the change in the revision" do
      revisor = PostRevisor.new(post)
      expect(revisor.revise!(user, { swapmeet_price: "200" }, force_new_version: true)).to eq(true)

      expect(post.topic.reload.swapmeet_listing.price_cents).to eq(20_000)
      expect(post.reload.revisions.last.modifications["swapmeet_price"]).to eq([25_000, 20_000])
    end

    it "rejects an invalid edit and keeps the old price" do
      revisor = PostRevisor.new(post)
      expect(revisor.revise!(user, { swapmeet_price: "-1" })).to eq(false)
      expect(post.topic.reload.swapmeet_listing.price_cents).to eq(25_000)
    end

    it "keeps the area when only the price changes" do
      PostRevisor.new(post).revise!(user, { swapmeet_price: "200" })
      expect(post.topic.reload.swapmeet_listing.area).to eq("Eastside")
    end
  end

  describe "serialization" do
    fab!(:admin)

    it "includes the listing on the topic view and topic list" do
      post = create_topic(category: for_sale, swapmeet_price: "250", swapmeet_area: "Eastside")
      create_topic(category: other)
      sign_in(admin)

      get "/t/#{post.topic_id}.json"
      expect(response.parsed_body["swapmeet_listing"]).to include(
        "price_cents" => 25_000,
        "price" => "250",
        "area" => "Eastside",
        "status" => "active",
      )

      get "/latest.json"
      topics = response.parsed_body["topic_list"]["topics"]
      listed = topics.find { |t| t["id"] == post.topic_id }
      expect(listed["swapmeet_listing"]).to include("price_cents" => 25_000)
      expect(topics.reject { |t| t["id"] == post.topic_id }).to all(
        satisfy { |t| !t.key?("swapmeet_listing") },
      )
    end
  end
end
