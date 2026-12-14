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

    expect(page).to have_css(".swapmeet-listing-title .swapmeet-price", text: "$250")
    expect(page).to have_css(".swapmeet-listing-title .swapmeet-area", text: "Eastside")

    listing = SwapmeetListing.last
    expect(listing).to have_attributes(price_cents: 25_000, area: "Eastside")

    topic_page.click_post_action_button(listing.topic.first_post, :edit)
    expect(find(".swapmeet-composer-price input").value).to eq("250")
    find(".swapmeet-composer-price input").fill_in(with: "200")
    composer.submit

    expect(page).to have_css(".swapmeet-listing-title .swapmeet-price", text: "$200")
    expect(listing.reload.price_cents).to eq(20_000)
    expect(listing.area).to eq("Eastside")

    visit("/latest")
    expect(page).to have_css(".swapmeet-listing-badge .swapmeet-price", text: "$200")
  end

  it "hides public replies on listings when they are turned off" do
    seller = Fabricate(:user, refresh_auto_groups: true)
    topic = Fabricate(:topic, user: seller, category: for_sale)
    Fabricate(:post, topic:, user: seller)
    SwapmeetListing.create!(topic:, currency: "USD", expires_at: 30.days.from_now)

    topic_page.visit_topic(topic)
    expect(page).to have_css("#topic-footer-buttons .create")
    expect(page).to have_css(".post-action-menu__reply")

    SiteSetting.swapmeet_public_replies = false
    topic_page.visit_topic(topic)

    expect(page).to have_css(".swapmeet-reply-to-seller")
    expect(page).to have_no_css("#topic-footer-buttons .create")
    expect(page).to have_no_css(".post-action-menu__reply")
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

    expect(page).to have_css(".swapmeet-listing-title .swapmeet-status", text: "SOLD")
    expect(page).to have_no_css(".swapmeet-mark-sold")
    expect(topic.reload).to be_closed

    find(".swapmeet-renew").click
    expect(page).to have_no_css(".swapmeet-listing-title .swapmeet-status")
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
    seller = Fabricate(:user, trust_level: TrustLevel[2])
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

  it "shows the listing craigslist style: title line, photo strip, posting details" do
    seller = Fabricate(:user, refresh_auto_groups: true)
    topic =
      Fabricate(:topic, user: seller, category: for_sale, title: "Antique walnut chest of drawers")
    first, second = Fabricate.times(2, :upload)
    Fabricate(
      :post,
      topic:,
      user: seller,
      raw: "Four drawers.\n\n![front](#{first.url})\n\n![side](#{second.url})",
      cooked:
        "<p>Four drawers.</p><p><img src=\"#{first.url}\" alt=\"front\"></p>" \
          "<p><img src=\"#{second.url}\" alt=\"side\"></p>",
    )
    SwapmeetListing.create!(
      topic:,
      currency: "USD",
      price_cents: 25_000,
      area: "Eastside",
      expires_at: 30.days.from_now,
    )

    topic_page.visit_topic(topic)

    expect(page).to have_css("h1 .swapmeet-listing-title .swapmeet-price", text: "$250")
    expect(page).to have_css("h1 .swapmeet-listing-title .swapmeet-area", text: "Eastside")

    cooked = find("#post_1 .cooked")
    expect(cooked).to have_css(":scope > .swapmeet-photos:first-child")
    expect(cooked).to have_css(".swapmeet-photos__photo", count: 2, visible: :all)
    expect(cooked).to have_css(".swapmeet-photos__photo.--current img[alt=front]")
    expect(cooked).to have_css(
      ".swapmeet-photos__photo:not(.--current) img[alt=side]",
      visible: :hidden,
    )
    expect(cooked).to have_css(":scope > p", text: "Four drawers.")

    cooked.all(".swapmeet-photos__thumb")[1].click
    expect(cooked).to have_css(".swapmeet-photos__photo.--current img[alt=side]")
    expect(cooked).to have_css(
      ".swapmeet-photos__photo:not(.--current) img[alt=front]",
      visible: :hidden,
    )

    details = find(".swapmeet-posting-details")
    expect(details).to have_text("post id: #{topic.id}")
    expect(details).to have_text("posted: ")
    expect(details).to have_text("expires: ")
    expect(details).to have_no_text("updated: ")
  end

  it "leaves photos alone in a plain topic" do
    topic = Fabricate(:topic, user:, category: for_sale)
    upload = Fabricate(:upload)
    Fabricate(
      :post,
      topic:,
      user:,
      raw: "Hi\n\n![pic](#{upload.url})",
      cooked: "<p>Hi</p><p><img src=\"#{upload.url}\" alt=\"pic\"></p>",
    )

    topic_page.visit_topic(topic)
    expect(page).to have_css("#post_1 .cooked img[alt=pic]")
    expect(page).to have_no_css(".swapmeet-photos")
    expect(page).to have_no_css(".swapmeet-posting-details")
  end

  it "lists a seller's listings on their profile with inline actions" do
    active = Fabricate(:topic, user:, category: for_sale, title: "Brass floor lamp for sale")
    Fabricate(:post, topic: active, user:)
    SwapmeetListing.create!(topic: active, currency: "USD", expires_at: 30.days.from_now)
    sold = Fabricate(:topic, user:, category: for_sale, title: "Standing desk for sale")
    Fabricate(:post, topic: sold, user:)
    SwapmeetListing.create!(
      topic: sold,
      status: "sold",
      currency: "USD",
      expires_at: 30.days.from_now,
    )
    sold.update!(closed: true)

    visit("/u/#{user.username}/activity")
    find(".user-nav__activity-swapmeet-listings a").click

    lamp_row = find(".topic-list-item[data-topic-id=\"#{active.id}\"]")
    desk_row = find(".topic-list-item[data-topic-id=\"#{sold.id}\"]")
    expect(desk_row).to have_css(".swapmeet-status", text: "SOLD")
    expect(desk_row).to have_css(".swapmeet-renew", text: "Relist")

    lamp_row.find(".swapmeet-mark-sold").click
    expect(page).to have_css(
      ".topic-list-item[data-topic-id=\"#{active.id}\"] .swapmeet-status",
      text: "SOLD",
    )
    expect(page).to have_current_path("/u/#{user.username}/activity/listings")
    expect(active.reload.swapmeet_listing.status).to eq("sold")
  end

  it "shows another user's listings without actions" do
    seller = Fabricate(:user, trust_level: TrustLevel[2])
    topic = Fabricate(:topic, user: seller, category: for_sale, title: "Brass floor lamp for sale")
    Fabricate(:post, topic:, user: seller)
    SwapmeetListing.create!(topic:, currency: "USD", expires_at: 30.days.from_now)

    visit("/u/#{seller.username}/activity/listings")
    expect(page).to have_css(
      ".topic-list-item[data-topic-id=\"#{topic.id}\"] .swapmeet-listing-badge",
    )
    expect(page).to have_no_css(".swapmeet-mark-sold")
  end

  it "hides listing fields outside swapmeet categories" do
    other = Fabricate(:category)
    visit("/c/#{other.slug}/#{other.id}")
    find("#create-topic").click
    expect(composer).to be_opened
    expect(page).to have_no_css(".swapmeet-composer-fields")
  end
end
