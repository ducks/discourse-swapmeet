# frozen_string_literal: true

RSpec.describe "Swapmeet classifieds index" do
  fab!(:user) { Fabricate(:user, refresh_auto_groups: true) }
  fab!(:seller) { Fabricate(:user, trust_level: TrustLevel[2]) }
  fab!(:classifieds) { Fabricate(:category, name: "Classifieds") }
  fab!(:for_sale) { Fabricate(:category, name: "For sale", parent_category: classifieds) }
  fab!(:housing) { Fabricate(:category, name: "Housing", parent_category: classifieds) }

  def listing!(category, title, price_cents)
    topic = Fabricate(:topic, title:, category:, user: seller)
    Fabricate(:post, topic:, user: seller)
    SwapmeetListing.create!(
      topic:,
      price_cents:,
      area: "Eastside",
      currency: "USD",
      expires_at: 30.days.from_now,
    )
    topic
  end

  fab!(:dresser) { listing!(for_sale, "Walnut dresser, six drawers", 25_000) }
  fab!(:apartment) { listing!(housing, "Sunny one bedroom near the park", 145_000) }

  before do
    SiteSetting.swapmeet_categories = classifieds.id.to_s
    sign_in(user)
  end

  it "shows a directory of sections with counts and links into each" do
    visit("/")
    find(".sidebar-section-link[data-link-name='swapmeet-index']").click

    expect(page).to have_current_path("/swapmeet")
    expect(page).to have_css(".swapmeet-index__title", text: "Classifieds")

    for_sale_entry = find(".swapmeet-section[data-category-id='#{for_sale.id}']")
    expect(for_sale_entry).to have_css(".swapmeet-section__count", text: "1")
    expect(find(".swapmeet-section[data-category-id='#{housing.id}']")).to have_css(
      ".swapmeet-section__count",
      text: "1",
    )

    for_sale_entry.find(".swapmeet-section__name a").click
    expect(page).to have_current_path(%r{/c/#{classifieds.slug}/#{for_sale.slug}/#{for_sale.id}})
  end

  it "links each area to the category's listings filtered by it" do
    SiteSetting.swapmeet_areas = "Eastside|Westside"
    visit("/swapmeet")

    find(".swapmeet-index__areas a", text: /eastside/i).click

    expect(page).to have_current_path(/swapmeet_area=Eastside/)
    expect(page).to have_css(".topic-list-item[data-topic-id='#{dresser.id}']")
    expect(find(".swapmeet-filter-area select").value).to eq("Eastside")
  end

  it "serves the directory at the root path when it is the homepage" do
    SiteSetting.default_homepage = "swapmeet"

    visit("/")
    expect(page).to have_css(".swapmeet-section[data-category-id='#{for_sale.id}']")
    expect(page).to have_current_path("/")

    visit("/latest")
    find("#site-logo").click
    expect(page).to have_css(".swapmeet-index")
    expect(page).to have_current_path("/")
  end

  it "lists listings as dated one-line rows without discussion columns" do
    visit("/c/#{for_sale.slug}/#{for_sale.id}")

    row = find(".topic-list-item.swapmeet-row[data-topic-id='#{dresser.id}']")
    expect(row).to have_css("td.swapmeet-posted time")
    expect(row).to have_css(".swapmeet-price", text: "$250")
    expect(page).to have_no_css(".topic-list td.views")
    expect(page).to have_no_css(".topic-list td.activity")
  end

  it "keeps the usual columns outside listing categories" do
    visit("/latest")
    expect(page).to have_css(".topic-list td.views")
    expect(page).to have_no_css(".topic-list td.swapmeet-posted")
  end

  it "opens the composer in the group's category from Post a listing" do
    visit("/swapmeet")
    find(".swapmeet-index__post").click

    expect(page).to have_css(".swapmeet-composer-price")
  end
end
