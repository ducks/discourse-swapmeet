# frozen_string_literal: true

RSpec.describe "Swapmeet topic list filters" do
  fab!(:user)
  fab!(:swapmeet) { Fabricate(:category, name: "Swapmeet") }
  fab!(:for_sale) { Fabricate(:category, name: "For sale", parent_category: swapmeet) }
  fab!(:other, :category)

  fab!(:couch) { listing("Leather couch, worn", 30_000, "Eastside") }
  fab!(:lamp) { listing("Brass floor lamp", 4_000, "Westside") }
  fab!(:boxes) { listing("Moving boxes", 0, "Eastside") }
  fab!(:mystery) { listing("Make an offer bike", nil, "Downtown") }
  fab!(:sold_desk) { listing("Standing desk", 20_000, "Eastside", status: "sold") }
  fab!(:expired_rug) { listing("Wool rug", 9_000, "Westside", status: "expired") }
  fab!(:chat_topic) { Fabricate(:topic, category: other, title: "General chat about things") }

  def listing(title, price_cents, area, status: "active")
    topic = Fabricate(:topic, category: for_sale, title: "#{title} for sale here")
    SwapmeetListing.create!(
      topic:,
      price_cents:,
      area:,
      status:,
      currency: "USD",
      expires_at: 30.days.from_now,
    )
    topic
  end

  before { SiteSetting.swapmeet_categories = swapmeet.id.to_s }

  def ids(path, **params)
    get path, params: params
    expect(response.status).to eq(200)
    response.parsed_body["topic_list"]["topics"].map { |t| t["id"] }
  end

  def category_path
    "/c/#{swapmeet.slug}/#{swapmeet.id}/l/latest.json"
  end

  it "shows only active listings in listing categories by default" do
    expect(ids(category_path)).to include(couch.id, lamp.id, boxes.id, mystery.id)
    expect(ids(category_path)).not_to include(sold_desk.id, expired_rug.id)
  end

  it "drops the About topic from listing categories, pinned or not" do
    for_sale.create_category_definition if for_sale.topic_id.nil?
    other.create_category_definition if other.topic_id.nil?
    about = for_sale.reload.topic
    about.update_pinned(true)
    section_path = "/c/#{swapmeet.slug}/#{for_sale.slug}/#{for_sale.id}/l/latest.json"

    expect(ids(section_path)).to include(couch.id)
    expect(ids(section_path)).not_to include(about.id)
    expect(ids(category_path)).not_to include(about.id)
    expect(ids("/c/#{other.slug}/#{other.id}/l/latest.json")).to include(other.reload.topic_id)
  end

  it "keeps sold and expired listings on lists outside listing categories" do
    expect(ids("/latest.json")).to include(sold_desk.id, expired_rug.id, chat_topic.id)
  end

  it "filters by status" do
    expect(ids(category_path, swapmeet_status: "sold")).to contain_exactly(sold_desk.id)
    expect(ids(category_path, swapmeet_status: "all")).to include(sold_desk.id, expired_rug.id)
  end

  it "filters by price range, excluding listings without a price" do
    expect(
      ids(category_path, swapmeet_min_price: "10", swapmeet_max_price: "300"),
    ).to contain_exactly(couch.id, lamp.id)
    expect(ids(category_path, swapmeet_max_price: "0")).to contain_exactly(boxes.id)
  end

  it "ignores unparseable prices" do
    expect(ids(category_path, swapmeet_min_price: "lots")).to include(couch.id, mystery.id)
  end

  it "combines area with status" do
    expect(ids(category_path, swapmeet_area: "east")).to contain_exactly(couch.id, boxes.id)
    expect(ids(category_path, swapmeet_area: "east", swapmeet_status: "all")).to contain_exactly(
      couch.id,
      boxes.id,
      sold_desk.id,
    )
  end

  it "matches configured areas exactly" do
    SiteSetting.swapmeet_areas = "Eastside|Westside|Downtown"
    expect(ids(category_path, swapmeet_area: "east")).to be_empty
    expect(ids(category_path, swapmeet_area: "Westside")).to contain_exactly(lamp.id)
  end

  it "sorts by price with unpriced listings last in both directions" do
    listed = [boxes, lamp, couch].map(&:id)
    expect(
      ids(category_path, order: "swapmeet_price", ascending: "true") & (listed + [mystery.id]),
    ).to eq(listed + [mystery.id])
    expect(ids(category_path, order: "swapmeet_price") & (listed + [mystery.id])).to eq(
      listed.reverse + [mystery.id],
    )
  end
end
