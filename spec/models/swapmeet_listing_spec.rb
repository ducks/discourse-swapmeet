# frozen_string_literal: true

RSpec.describe SwapmeetListing do
  fab!(:topic)

  def create_listing(**attrs)
    described_class.create!(topic:, currency: "USD", expires_at: 30.days.from_now, **attrs)
  end

  it "rejects unknown statuses at the database level" do
    listing = create_listing
    expect { listing.update_columns(status: "pending") }.to raise_error(
      ActiveRecord::StatementInvalid,
      /swapmeet_listings_status_check/,
    )
  end

  it "rejects negative prices at the database level" do
    listing = create_listing
    expect { listing.update_columns(price_cents: -1) }.to raise_error(
      ActiveRecord::StatementInvalid,
      /swapmeet_listings_price_check/,
    )
  end

  it "allows one listing per topic" do
    create_listing
    expect(described_class.new(topic:, currency: "USD", expires_at: 1.day.from_now)).not_to be_valid
  end

  it "is removed with its topic" do
    create_listing
    topic.destroy!
    expect(described_class.count).to eq(0)
  end
end
