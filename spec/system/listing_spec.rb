# frozen_string_literal: true

RSpec.describe "Swapmeet listings" do
  fab!(:user) { Fabricate(:user, refresh_auto_groups: true) }
  fab!(:swapmeet) { Fabricate(:category, name: "Swapmeet") }
  fab!(:for_sale) { Fabricate(:category, name: "For sale", parent_category: swapmeet) }

  let(:composer) { PageObjects::Components::Composer.new }
  let(:topic_page) { PageObjects::Pages::Topic.new }

  before do
    SiteSetting.swapmeet_categories = swapmeet.id.to_s
    sign_in(user)
  end

  it "posts, shows, and edits a listing" do
    visit("/c/#{for_sale.slug}/#{for_sale.id}")
    find("#create-topic").click

    composer.fill_title("Mid-century walnut dresser")
    composer.fill_content("Six drawers, some scratches on top, pickup only.")
    find(".swapmeet-composer-price input").fill_in(with: "250")
    find(".swapmeet-composer-area input").fill_in(with: "Eastside")
    composer.submit

    expect(page).to have_css(".swapmeet-listing-header .swapmeet-price", text: "$250")
    expect(page).to have_css(".swapmeet-listing-header .swapmeet-area", text: "Eastside")

    listing = SwapmeetListing.last
    expect(listing).to have_attributes(price_cents: 25_000, area: "Eastside")

    topic_page.click_post_action_button(listing.topic.first_post, :edit)
    expect(find(".swapmeet-composer-price input").value).to eq("250")
    find(".swapmeet-composer-price input").fill_in(with: "200")
    composer.submit

    expect(page).to have_css(".swapmeet-listing-header .swapmeet-price", text: "$200")
    expect(listing.reload.price_cents).to eq(20_000)
    expect(listing.area).to eq("Eastside")

    visit("/latest")
    expect(page).to have_css(".swapmeet-listing-badge .swapmeet-price", text: "$200")
  end

  it "lets the seller mark a listing sold and relist it" do
    topic = Fabricate(:topic, user:, category: for_sale)
    Fabricate(:post, topic:, user:)
    SwapmeetListing.create!(
      topic:,
      currency: "USD",
      price_cents: 5000,
      expires_at: 30.days.from_now,
    )

    topic_page.visit_topic(topic)
    find(".swapmeet-mark-sold").click

    expect(page).to have_css(".swapmeet-listing-header .swapmeet-status", text: "SOLD")
    expect(page).to have_no_css(".swapmeet-mark-sold")
    expect(topic.reload).to be_closed

    find(".swapmeet-renew").click
    expect(page).to have_no_css(".swapmeet-listing-header .swapmeet-status")
    expect(page).to have_css(".swapmeet-mark-sold")
    expect(topic.reload).not_to be_closed
  end

  it "opens a private message to the seller" do
    seller = Fabricate(:user, username: "dresser_seller")
    topic = Fabricate(:topic, user: seller, category: for_sale, title: "Mid-century walnut dresser")
    Fabricate(:post, topic:, user: seller)
    SwapmeetListing.create!(topic:, currency: "USD", expires_at: 30.days.from_now)

    topic_page.visit_topic(topic)
    find(".swapmeet-reply-to-seller").click

    expect(composer).to be_opened
    expect(page).to have_css("#private-message-users", text: "dresser_seller")
    expect(composer).to have_input_title("Re: Mid-century walnut dresser")
    expect(composer).to have_value("About your listing: #{topic.url}")

    composer.submit
    expect(page).to have_current_path(%r{\A/t/})
    message = Topic.private_messages.last
    expect(message.topic_allowed_users.pluck(:user_id)).to contain_exactly(user.id, seller.id)
  end

  it "asks logged-out visitors to log in before replying" do
    seller = Fabricate(:user)
    topic = Fabricate(:topic, user: seller, category: for_sale)
    Fabricate(:post, topic:, user: seller)
    SwapmeetListing.create!(topic:, currency: "USD", expires_at: 30.days.from_now)

    Capybara.reset_sessions!
    topic_page.visit_topic(topic)
    find(".swapmeet-reply-to-seller").click
    expect(page).to have_css("#login-account-name")
  end

  it "hides the reply button from the seller" do
    topic = Fabricate(:topic, user:, category: for_sale)
    Fabricate(:post, topic:, user:)
    SwapmeetListing.create!(topic:, currency: "USD", expires_at: 30.days.from_now)

    topic_page.visit_topic(topic)
    expect(page).to have_css(".swapmeet-listing-header")
    expect(page).to have_no_css(".swapmeet-reply-to-seller")
  end

  it "hides listing fields outside swapmeet categories" do
    other = Fabricate(:category)
    visit("/c/#{other.slug}/#{other.id}")
    find("#create-topic").click
    expect(composer).to be_opened
    expect(page).to have_no_css(".swapmeet-composer-fields")
  end
end
