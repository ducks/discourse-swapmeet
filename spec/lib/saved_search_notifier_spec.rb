# frozen_string_literal: true

RSpec.describe DiscourseSwapmeet::SavedSearchNotifier do
  fab!(:seller, :user)
  fab!(:buyer, :user)
  fab!(:swapmeet) { Fabricate(:category, name: "Swapmeet") }
  fab!(:for_sale) { Fabricate(:category, name: "For sale", parent_category: swapmeet) }
  fab!(:housing) { Fabricate(:category, name: "Housing", parent_category: swapmeet) }

  before { SiteSetting.swapmeet_categories = swapmeet.id.to_s }

  def listing(price_cents: 5_000, area: "Eastside", category: for_sale, user: seller)
    topic = Fabricate(:topic, user:, category:, title: "Brass floor lamp for sale here")
    SwapmeetListing.create!(
      topic:,
      price_cents:,
      area:,
      currency: "USD",
      expires_at: 30.days.from_now,
    )
  end

  def search(user: buyer, category: for_sale, **attrs)
    SwapmeetSavedSearch.create!(user:, category:, **attrs)
  end

  def notified_ids(listing)
    described_class.notify(listing)
    Notification.where(
      topic_id: listing.topic_id,
      notification_type: Notification.types[:custom],
    ).pluck(:user_id)
  end

  describe "matching" do
    it "matches the search's own category and its subcategories" do
      on_section = search
      on_parent = search(category: swapmeet)
      search(category: housing)

      expect(SwapmeetSavedSearch.matching(listing)).to contain_exactly(on_section, on_parent)
    end

    it "matches searches on every category above a subsection" do
      SiteSetting.max_category_nesting = 3
      furniture = Fabricate(:category, name: "Furniture", parent_category: for_sale)
      on_subsection = search(category: furniture)
      on_section = search
      on_parent = search(category: swapmeet)
      search(category: housing)

      expect(SwapmeetSavedSearch.matching(listing(category: furniture))).to contain_exactly(
        on_subsection,
        on_section,
        on_parent,
      )
    end

    it "applies the price range inclusively" do
      inside = search(min_price_cents: 5_000, max_price_cents: 5_000)
      search(min_price_cents: 5_001)
      search(max_price_cents: 4_999)

      expect(SwapmeetSavedSearch.matching(listing)).to contain_exactly(inside)
    end

    it "matches unpriced listings only without a price range" do
      open = search
      search(max_price_cents: 10_000)

      expect(SwapmeetSavedSearch.matching(listing(price_cents: nil))).to contain_exactly(open)
    end

    it "matches area as a case-insensitive substring without configured areas" do
      hit = search(area: "east")
      search(area: "West")

      expect(SwapmeetSavedSearch.matching(listing(area: "Eastside"))).to contain_exactly(hit)
    end

    it "matches area exactly when areas are configured" do
      SiteSetting.swapmeet_areas = "Eastside|East"
      exact = search(area: "Eastside")
      search(area: "East")

      expect(SwapmeetSavedSearch.matching(listing(area: "Eastside"))).to contain_exactly(exact)
    end

    it "skips the seller's own searches" do
      search(user: seller)
      expect(SwapmeetSavedSearch.matching(listing)).to be_empty
    end
  end

  describe ".notify" do
    it "sends one notification per user however many searches match" do
      search
      search(category: swapmeet)
      item = listing

      expect(notified_ids(item)).to eq([buyer.id])
      data = JSON.parse(Notification.last.data)
      expect(data).to include(
        "message" => "swapmeet.saved_search_match",
        "display_username" => seller.username,
        "topic_title" => item.topic.title,
      )
      expect(notified_ids(item)).to eq([buyer.id])
    end

    it "skips users who muted or ignored the seller" do
      muter = Fabricate(:user)
      ignorer = Fabricate(:user)
      [buyer, muter, ignorer].each { |user| search(user:) }
      MutedUser.create!(user: muter, muted_user: seller)
      IgnoredUser.create!(user: ignorer, ignored_user: seller, expiring_at: 1.month.from_now)

      expect(notified_ids(listing)).to eq([buyer.id])
    end

    it "skips users who cannot see the topic" do
      for_sale.set_permissions(staff: :full)
      for_sale.save!
      search

      expect(notified_ids(listing)).to be_empty
    end

    it "does nothing for a listing that is no longer active" do
      search
      item = listing
      item.update!(status: "sold")

      expect(notified_ids(item)).to be_empty
    end
  end
end
