# frozen_string_literal: true

RSpec.describe DiscourseSwapmeet::SavedSearchDigest do
  fab!(:seller, :user)
  fab!(:buyer, :user)
  fab!(:swapmeet) { Fabricate(:category, name: "Swapmeet") }

  before do
    SiteSetting.swapmeet_categories = swapmeet.id.to_s
    SwapmeetSavedSearch.create!(user: buyer, category: swapmeet)
    Jobs.run_immediately!
  end

  def post_listing(title, price_cents: 4_000, area: "Eastside")
    topic = Fabricate(:topic, user: seller, category: swapmeet, title:)
    Fabricate(:post, topic:, user: seller)
    listing =
      SwapmeetListing.create!(
        topic:,
        price_cents:,
        area:,
        currency: "USD",
        expires_at: 30.days.from_now,
      )
    DiscourseSwapmeet::SavedSearchNotifier.notify(listing)
    listing
  end

  def deliver
    ActionMailer::Base.deliveries.clear
    described_class.deliver(buyer.reload)
  end

  it "emails unread matches with links, prices and areas" do
    post_listing("Brass floor lamp for sale")
    post_listing("Free moving boxes for pickup", price_cents: 0, area: nil)

    expect(deliver).to eq(true)
    mail = ActionMailer::Base.deliveries.sole
    expect(mail.to).to eq([buyer.email])
    expect(mail.subject).to include("2 new listings match your saved searches")
    body = mail.text_part.body.to_s
    expect(body).to include("[Brass floor lamp for sale](#{Discourse.base_url}/t/")
    expect(body).to include("40 USD · Eastside")
    expect(body).to include("Free moving boxes for pickup")
    expect(body).to include("/u/#{buyer.username}/activity/saved-searches")
    expect(mail.header["List-Unsubscribe"].to_s).to include("/email/unsubscribe/")
    expect(body).to include("To unsubscribe from these emails")
  end

  it "only sends matches newer than the last digest" do
    post_listing("Brass floor lamp for sale")
    expect(deliver).to eq(true)
    expect(deliver).to eq(false)

    freeze_time(1.minute.from_now)
    post_listing("Walnut side table for sale")
    expect(deliver).to eq(true)
    body = ActionMailer::Base.deliveries.sole.text_part.body.to_s
    expect(body).to include("Walnut side table")
    expect(body).not_to include("Brass floor lamp")
  end

  it "skips matches already read on the site" do
    post_listing("Brass floor lamp for sale")
    Notification.where(user: buyer).update_all(read: true)
    expect(deliver).to eq(false)
  end

  it "skips listings that are no longer active" do
    post_listing("Brass floor lamp for sale").update!(status: "sold")
    expect(deliver).to eq(false)
  end

  it "skips matches older than a day" do
    post_listing("Brass floor lamp for sale")
    freeze_time(25.hours.from_now)
    expect(deliver).to eq(false)
  end

  it "respects the user's digest preference and email level" do
    post_listing("Brass floor lamp for sale")

    SwapmeetDigestPreference.set_enabled!(buyer, false)
    expect(deliver).to eq(false)

    SwapmeetDigestPreference.set_enabled!(buyer, true)
    buyer.user_option.update!(email_level: UserOption.email_level_types[:never])
    expect(deliver).to eq(false)
  end

  it "runs from the daily job for every user with pending matches" do
    post_listing("Brass floor lamp for sale")
    ActionMailer::Base.deliveries.clear

    Jobs::SwapmeetSavedSearchDigest.new.execute({})
    expect(ActionMailer::Base.deliveries.map(&:to)).to eq([[buyer.email]])

    SiteSetting.swapmeet_saved_search_digest = false
    freeze_time(1.minute.from_now)
    post_listing("Walnut side table for sale")
    ActionMailer::Base.deliveries.clear
    Jobs::SwapmeetSavedSearchDigest.new.execute({})
    expect(ActionMailer::Base.deliveries).to be_empty
  end
end
