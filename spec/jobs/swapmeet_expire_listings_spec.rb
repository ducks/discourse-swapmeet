# frozen_string_literal: true

RSpec.describe Jobs::SwapmeetExpireListings do
  fab!(:topic)
  fab!(:fresh_topic, :topic)

  it "expires active listings past their expiry and leaves the rest" do
    stale = SwapmeetListing.create!(topic:, currency: "USD", expires_at: 1.minute.ago)
    fresh = SwapmeetListing.create!(topic: fresh_topic, currency: "USD", expires_at: 1.day.from_now)

    described_class.new.execute({})

    expect(stale.reload.status).to eq("expired")
    expect(topic.reload).to be_closed
    expect(fresh.reload.status).to eq("active")
    expect(fresh_topic.reload).not_to be_closed
  end

  it "skips sold listings" do
    sold =
      SwapmeetListing.create!(topic:, currency: "USD", status: "sold", expires_at: 1.minute.ago)
    described_class.new.execute({})
    expect(sold.reload.status).to eq("sold")
  end

  it "does nothing when the plugin is disabled" do
    SiteSetting.swapmeet_enabled = false
    stale = SwapmeetListing.create!(topic:, currency: "USD", expires_at: 1.minute.ago)
    described_class.new.execute({})
    expect(stale.reload.status).to eq("active")
  end
end
