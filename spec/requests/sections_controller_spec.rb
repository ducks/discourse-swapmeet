# frozen_string_literal: true

RSpec.describe DiscourseSwapmeet::SectionsController do
  fab!(:seller) { Fabricate(:user, trust_level: TrustLevel[2]) }
  fab!(:classifieds) { Fabricate(:category, name: "Classifieds") }
  fab!(:for_sale) { Fabricate(:category, name: "For sale", parent_category: classifieds) }
  fab!(:housing) { Fabricate(:category, name: "Housing", parent_category: classifieds) }
  fab!(:staff_only) do
    Fabricate(
      :private_category,
      name: "Staff swap",
      parent_category: classifieds,
      group: Group[:staff],
    )
  end

  before { SiteSetting.swapmeet_categories = classifieds.id.to_s }

  def listing!(category, title, status: "active", price_cents: 1000, visible: true)
    topic = Fabricate(:topic, title:, category:, user: seller, visible:)
    Fabricate(:post, topic:, user: seller)
    SwapmeetListing.create!(
      topic:,
      status:,
      price_cents:,
      currency: "USD",
      expires_at: 30.days.from_now,
    )
  end

  def sections
    get "/swapmeet/sections.json"
    expect(response.status).to eq(200)
    response.parsed_body["groups"].sole["sections"]
  end

  it "lists each section with its active listing count and newest listings" do
    listing!(for_sale, "Walnut dresser for sale here")
    listing!(for_sale, "Hybrid bike in good shape")
    listing!(for_sale, "Sold camera body only", status: "sold")
    listing!(for_sale, "Unlisted lamp by a moderator", visible: false)
    listing!(housing, "Sunny one bedroom near park")

    by_name = sections.index_by { |s| s["name"] }

    expect(by_name.keys).to contain_exactly("For sale", "Housing")
    expect(by_name["For sale"]["count"]).to eq(2)
    expect(by_name["For sale"]["latest"].map { |l| l["title"] }).to contain_exactly(
      "Walnut dresser for sale here",
      "Hybrid bike in good shape",
    )
    expect(by_name["For sale"]["latest"].first["listing"]["price"]).to eq("10")
    expect(by_name["Housing"]["count"]).to eq(1)
  end

  it "lists subsections and rolls them into their section" do
    SiteSetting.max_category_nesting = 3
    furniture = Fabricate(:category, name: "Furniture", parent_category: for_sale)
    bikes = Fabricate(:category, name: "Bikes", parent_category: for_sale)
    listing!(for_sale, "Walnut dresser for sale here")
    listing!(furniture, "Oak bed frame with headboard")
    listing!(bikes, "Hybrid bike in good shape")
    listing!(bikes, "Sold road bike frame only", status: "sold")

    by_name = sections.index_by { |s| s["name"] }

    expect(by_name.keys).to contain_exactly("For sale", "Housing")
    expect(by_name["For sale"]["count"]).to eq(3)
    expect(by_name["For sale"]["latest"].size).to eq(3)
    expect(by_name["For sale"]["subsections"]).to contain_exactly(
      include("name" => "Furniture", "count" => 1, "url" => furniture.url),
      include("name" => "Bikes", "count" => 1),
    )
    expect(by_name["Housing"]["subsections"]).to eq([])
  end

  it "includes sections a user can see and hides the rest" do
    listing!(staff_only, "Staff only listing title here")

    expect(sections.map { |s| s["name"] }).not_to include("Staff swap")

    sign_in(Fabricate(:admin))
    expect(sections.map { |s| s["name"] }).to include("Staff swap")
  end

  it "treats a configured category without subcategories as one section" do
    solo = Fabricate(:category, name: "Free stuff")
    SiteSetting.swapmeet_categories = solo.id.to_s
    listing!(solo, "Free moving boxes on the porch")

    expect(sections.sole).to include("name" => "Free stuff", "count" => 1)
  end

  it "serves the page shell for a direct visit" do
    get "/swapmeet"
    expect(response.status).to eq(200)
    expect(response.body).to include("<html")
  end
end
