# frozen_string_literal: true

RSpec.describe DiscourseSwapmeet::SavedSearchesController do
  fab!(:user)
  fab!(:other_user, :user)
  fab!(:swapmeet) { Fabricate(:category, name: "Swapmeet") }
  fab!(:for_sale) { Fabricate(:category, name: "For sale", parent_category: swapmeet) }
  fab!(:other, :category)

  before { SiteSetting.swapmeet_categories = swapmeet.id.to_s }

  def create(**params)
    post "/swapmeet/saved_searches.json", params: { category_id: for_sale.id, **params }
  end

  it "requires login" do
    create
    expect(response.status).to eq(403)
  end

  context "when logged in" do
    before { sign_in(user) }

    it "saves a search and lists it back" do
      create(swapmeet_min_price: "$1,000", swapmeet_max_price: "2500.5", swapmeet_area: "East")

      expect(response.status).to eq(200)
      expect(SwapmeetSavedSearch.last).to have_attributes(
        user_id: user.id,
        category_id: for_sale.id,
        min_price_cents: 100_000,
        max_price_cents: 250_050,
        area: "East",
      )

      get "/swapmeet/saved_searches.json"
      saved = response.parsed_body["saved_searches"].sole
      expect(saved).to include("min_price" => "1000", "max_price" => "2500.50", "area" => "East")
      expect(saved["url"]).to start_with(for_sale.url + "?")
      expect(saved["url"]).to include("swapmeet_min_price=1000")
    end

    it "rejects categories that are not listing categories" do
      create(category_id: other.id)
      expect(response.status).to eq(400)
    end

    it "rejects invalid prices and an inverted range" do
      create(swapmeet_min_price: "cheap")
      expect(response.status).to eq(422)
      expect(response.parsed_body["errors"]).to eq([I18n.t("swapmeet.errors.invalid_price")])

      create(swapmeet_min_price: "50", swapmeet_max_price: "10")
      expect(response.status).to eq(422)
      expect(response.parsed_body["errors"]).to eq([I18n.t("swapmeet.errors.price_range_order")])
    end

    it "rejects unknown areas when areas are configured" do
      SiteSetting.swapmeet_areas = "Eastside|Westside"
      create(swapmeet_area: "Moon")
      expect(response.status).to eq(422)
    end

    it "enforces the per-user limit" do
      SiteSetting.swapmeet_max_saved_searches = 1
      create
      create
      expect(response.status).to eq(422)
      expect(SwapmeetSavedSearch.where(user:).count).to eq(1)
    end

    it "reports and toggles the digest preference" do
      get "/swapmeet/saved_searches.json"
      expect(response.parsed_body["digest_enabled"]).to eq(true)

      put "/swapmeet/saved_searches/digest.json", params: { enabled: false }
      expect(response.status).to eq(200)
      expect(SwapmeetDigestPreference.enabled_for?(user)).to eq(false)

      get "/swapmeet/saved_searches.json"
      expect(response.parsed_body["digest_enabled"]).to eq(false)
    end

    it "only lists and deletes the user's own searches" do
      mine = SwapmeetSavedSearch.create!(user:, category: for_sale)
      theirs = SwapmeetSavedSearch.create!(user: other_user, category: for_sale)

      get "/swapmeet/saved_searches.json"
      expect(response.parsed_body["saved_searches"].map { |s| s["id"] }).to eq([mine.id])

      delete "/swapmeet/saved_searches/#{theirs.id}.json"
      expect(response.status).to eq(404)

      delete "/swapmeet/saved_searches/#{mine.id}.json"
      expect(response.status).to eq(200)
      expect(SwapmeetSavedSearch.exists?(mine.id)).to eq(false)
    end
  end
end
