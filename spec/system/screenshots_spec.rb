# frozen_string_literal: true

require_relative "../../lib/discourse_swapmeet/dev_seed"

# Not a test: renders the main pages on seed data into docs/screenshots.
# Run with `make screenshots`; skipped otherwise.
RSpec.describe "Swapmeet screenshots", if: ENV["SWAPMEET_SCREENSHOTS"].present? do
  fab!(:buyer) do
    Fabricate(:user, username: "pat_buyer", trust_level: TrustLevel[2], refresh_auto_groups: true)
  end

  let(:composer) { PageObjects::Components::Composer.new }
  let(:out_dir) { File.expand_path("../../docs/screenshots", __dir__) }

  before do
    SiteSetting.title = "Swapmeet"
    DiscourseSwapmeet::DevSeed.new.run!
    size = is_mobile? ? { width: 390, height: 844 } : { width: 1280, height: 900 }
    page.driver.with_playwright_page { |pw| pw.set_viewport_size(**size) }
  end

  def shot(name, full_page: false)
    expect(page).to have_no_css(".spinner")
    page.driver.with_playwright_page do |pw|
      pw.screenshot(path: File.join(out_dir, "#{name}.png"), fullPage: full_page, scale: "css")
    end
  end

  def section(name)
    Category.find_by!(name: name, parent_category_id: SiteSetting.swapmeet_categories_map.first)
  end

  it "captures the main pages" do
    for_sale = section("For sale")
    seller = User.find_by!(username: DiscourseSwapmeet::DevSeed::SELLERS.first)

    sign_in(buyer)

    visit("/swapmeet")
    expect(page).to have_css(".swapmeet-section", count: DiscourseSwapmeet::DevSeed::SECTIONS.size)
    shot("01-index")

    visit("/c/#{for_sale.slug}/#{for_sale.id}")
    expect(page).to have_css(".swapmeet-listing-badge")
    shot("02-section-list")

    find(".swapmeet-view-gallery").click
    expect(page).to have_css(".swapmeet-gallery")
    shot("03-section-gallery")
    find(".swapmeet-view-list").click

    topic = Topic.find_by!(title: "Antique walnut chest of drawers")
    visit(topic.url)
    expect(page).to have_css(".swapmeet-listing-header")
    shot("04-listing")

    SwapmeetSavedSearch.create!(user: buyer, category_id: for_sale.id, max_price_cents: 20_000)
    SwapmeetSavedSearch.create!(
      user: buyer,
      category_id: section("Housing").id,
      area: DiscourseSwapmeet.areas.first,
    )
    visit("/u/#{buyer.username}/activity/saved-searches")
    expect(page).to have_css(".swapmeet-saved-searches")
    shot("05-saved-searches")

    visit("/c/#{for_sale.slug}/#{for_sale.id}")
    find("#create-topic").click
    expect(page).to have_css(".swapmeet-composer-price")
    composer.fill_title("Road bike, 56cm aluminum frame")
    composer.fill_content("Shimano 105, new bar tape. Pickup only.")
    find(".swapmeet-composer-price input").fill_in(with: "425")
    shot("06-composer")

    sign_in(seller)
    visit("/u/#{seller.username}/activity/listings")
    expect(page).to have_css(".swapmeet-listing-badge")
    shot("07-my-listings")
  end

  it "captures the main pages on a phone", mobile: true do
    for_sale = section("For sale")
    sign_in(buyer)

    visit("/swapmeet")
    expect(page).to have_css(".swapmeet-section", count: DiscourseSwapmeet::DevSeed::SECTIONS.size)
    shot("mobile-01-index", full_page: true)

    visit("/c/#{for_sale.slug}/#{for_sale.id}")
    expect(page).to have_css(".swapmeet-listing-badge")
    shot("mobile-02-section-list")

    find(".swapmeet-view-gallery").click
    expect(page).to have_css(".swapmeet-gallery")
    shot("mobile-03-section-gallery")

    topic = Topic.find_by!(title: "Antique walnut chest of drawers")
    visit(topic.url)
    expect(page).to have_css(".swapmeet-photos")
    shot("mobile-04-listing", full_page: true)

    visit("/c/#{for_sale.slug}/#{for_sale.id}")
    find("#create-topic").click
    expect(page).to have_css(".swapmeet-composer-price")
    shot("mobile-05-composer")
  end
end
