# frozen_string_literal: true

RSpec.describe "Swapmeet saved searches" do
  fab!(:user)
  # TL2 so core's hide_new_user_profiles leaves the profile visible.
  fab!(:seller) { Fabricate(:user, username: "lamp_seller", trust_level: TrustLevel[2]) }
  fab!(:swapmeet) { Fabricate(:category, name: "Swapmeet") }

  let(:toasts) { PageObjects::Components::Toasts.new }
  let(:user_menu) { PageObjects::Components::UserMenu.new }

  before do
    SiteSetting.swapmeet_categories = swapmeet.id.to_s
    sign_in(user)
  end

  it "saves the applied filters, lists them on the profile, and deletes them" do
    visit("/c/#{swapmeet.slug}/#{swapmeet.id}?swapmeet_max_price=50&swapmeet_area=East")
    find(".swapmeet-save-search").click
    expect(toasts).to have_success(I18n.t("js.swapmeet.saved_searches.saved"))

    search = SwapmeetSavedSearch.sole
    expect(search).to have_attributes(
      user_id: user.id,
      category_id: swapmeet.id,
      max_price_cents: 5_000,
      area: "East",
    )

    visit("/u/#{user.username}/activity")
    find(".user-nav__activity-swapmeet-saved-searches a").click
    row = find(".swapmeet-saved-search[data-search-id='#{search.id}']")
    expect(row).to have_css(".swapmeet-saved-search__summary", text: "Up to $50 · East")
    expect(row).to have_css(".badge-category__name", text: "Swapmeet")

    row.find(".swapmeet-saved-search-delete").click
    expect(page).to have_css(".swapmeet-saved-searches__empty")
    expect(SwapmeetSavedSearch.count).to eq(0)
  end

  it "toggles the digest email from the saved searches tab" do
    visit("/u/#{user.username}/activity/saved-searches")
    checkbox = find(".swapmeet-saved-searches__digest input")
    expect(checkbox).to be_checked

    checkbox.click
    try_until_success { expect(SwapmeetDigestPreference.enabled_for?(user)).to eq(false) }

    page.refresh
    expect(find(".swapmeet-saved-searches__digest input")).not_to be_checked
  end

  it "keeps the tab off other users' profiles" do
    visit("/u/#{seller.username}/activity")
    expect(page).to have_css(".user-nav__activity-swapmeet-listings")
    expect(page).to have_no_css(".user-nav__activity-swapmeet-saved-searches")

    visit("/u/#{seller.username}/activity/saved-searches")
    expect(page).to have_no_css(".swapmeet-saved-searches")
  end

  it "shows a match in the user menu" do
    SwapmeetSavedSearch.create!(user:, category: swapmeet)
    topic = Fabricate(:topic, user: seller, category: swapmeet, title: "Brass floor lamp for sale")
    Fabricate(:post, topic:, user: seller)
    listing = SwapmeetListing.create!(topic:, currency: "USD", expires_at: 30.days.from_now)
    DiscourseSwapmeet::SavedSearchNotifier.notify(listing)

    visit("/")
    user_menu.open
    item = find(".user-menu .notification.custom", text: "Brass floor lamp for sale")
    expect(item).to have_text("lamp_seller")
    expect(item).to have_css(".d-icon-bell")
    item.click
    expect(page).to have_current_path(%r{\A/t/brass-floor-lamp-for-sale/#{topic.id}})
  end
end
