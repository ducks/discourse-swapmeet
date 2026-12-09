# frozen_string_literal: true

RSpec.describe "Swapmeet user listings" do
  # TL2 so core's hide_new_user_profiles doesn't hide a seller with no posts.
  fab!(:seller) { Fabricate(:user, trust_level: TrustLevel[2]) }
  fab!(:buyer, :user)
  fab!(:swapmeet) { Fabricate(:category, name: "Swapmeet") }
  fab!(:for_sale) { Fabricate(:category, name: "For sale", parent_category: swapmeet) }

  fab!(:couch) { listing("Leather couch", "active") }
  fab!(:desk) { listing("Standing desk", "sold") }
  fab!(:rug) { listing("Wool rug", "expired") }
  fab!(:chat_topic) { Fabricate(:topic, user: seller, title: "Not a listing, just chatting") }
  fab!(:someone_elses) { listing("Brass floor lamp", "active", user: buyer) }

  def listing(title, status, user: seller)
    topic = Fabricate(:topic, user:, category: for_sale, title: "#{title} for sale here")
    SwapmeetListing.create!(topic:, status:, currency: "USD", expires_at: 30.days.from_now)
    topic
  end

  def listed(**params)
    get "/topics/created-by/#{seller.username}.json",
        params: {
          swapmeet_listings_only: true,
          **params,
        }
    expect(response.status).to eq(200)
    response.parsed_body["topic_list"]["topics"]
  end

  before { SiteSetting.swapmeet_categories = swapmeet.id.to_s }

  it "lists every listing the user created, whatever its status" do
    expect(listed.map { |t| t["id"] }).to contain_exactly(couch.id, desk.id, rug.id)
  end

  it "narrows by status when asked" do
    expect(listed(swapmeet_status: "sold").map { |t| t["id"] }).to eq([desk.id])
  end

  it "leaves the plain created-by list alone" do
    get "/topics/created-by/#{seller.username}.json"
    ids = response.parsed_body["topic_list"]["topics"].map { |t| t["id"] }
    expect(ids).to include(chat_topic.id, couch.id, desk.id, rug.id)
  end

  it "includes manage permissions for the seller only" do
    sign_in(seller)
    rows = listed.index_by { |t| t["id"] }
    expect(rows[couch.id]["swapmeet_listing"]).to include("can_mark_sold" => true)
    expect(rows[desk.id]["swapmeet_listing"]).to include(
      "can_mark_sold" => false,
      "can_renew" => true,
    )

    sign_in(buyer)
    expect(listed.map { |t| t["swapmeet_listing"] }).to all(
      include("can_mark_sold" => false, "can_renew" => false),
    )
  end
end
