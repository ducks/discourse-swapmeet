# frozen_string_literal: true

RSpec.describe DiscourseSwapmeet::ListingLifecycle do
  fab!(:seller) { Fabricate(:user, refresh_auto_groups: true) }
  fab!(:topic) { Fabricate(:topic, user: seller) }

  let!(:listing) { SwapmeetListing.create!(topic:, currency: "USD", expires_at: 30.days.from_now) }

  def lifecycle
    described_class.new(listing.reload, seller)
  end

  before { SiteSetting.swapmeet_renew_after_days = 3 }

  describe "#mark_sold!" do
    it "marks the listing sold and closes the topic" do
      freeze_time
      lifecycle.mark_sold!

      expect(listing.reload).to have_attributes(
        status: "sold",
        closed_at: be_within(1.second).of(Time.zone.now),
      )
      expect(topic.reload).to be_closed
    end

    it "refuses a listing that is already sold" do
      lifecycle.mark_sold!
      expect { lifecycle.mark_sold! }.to raise_error(described_class::Error)
    end
  end

  describe "#expire!" do
    it "expires the listing and closes the topic" do
      lifecycle.expire!
      expect(listing.reload.status).to eq("expired")
      expect(topic.reload).to be_closed
    end
  end

  describe "#renew!" do
    it "refuses an active listing renewed too recently" do
      expect { lifecycle.renew! }.to raise_error(described_class::Error, /too recently/)
    end

    it "extends and bumps an active listing once renewable" do
      topic.update_columns(bumped_at: 10.days.ago)
      freeze_time 4.days.from_now

      lifecycle.renew!

      expect(listing.reload).to have_attributes(
        status: "active",
        renewed_at: be_within(1.second).of(Time.zone.now),
        expires_at: be_within(1.second).of(SiteSetting.swapmeet_listing_days.days.from_now),
      )
      expect(topic.reload.bumped_at).to eq_time(Time.zone.now)
    end

    it "measures the renew window from the last renewal" do
      freeze_time 4.days.from_now
      lifecycle.renew!
      freeze_time 1.day.from_now
      expect { lifecycle.renew! }.to raise_error(described_class::Error, /too recently/)
    end

    it "relists an expired listing and reopens its topic" do
      lifecycle.expire!
      lifecycle.renew!

      expect(listing.reload).to have_attributes(status: "active", closed_at: nil)
      expect(topic.reload).not_to be_closed
    end

    it "does not reopen an active listing a moderator closed" do
      freeze_time 4.days.from_now
      topic.update_status("closed", true, Discourse.system_user)

      expect { lifecycle.renew! }.to raise_error(described_class::Error, /moderator/)
      expect(topic.reload).to be_closed
    end

    it "applies the active listing cap when relisting" do
      SiteSetting.swapmeet_max_active_listings = 1
      lifecycle.mark_sold!
      other = Fabricate(:topic, user: seller)
      SwapmeetListing.create!(topic: other, currency: "USD", expires_at: 30.days.from_now)

      expect { lifecycle.renew! }.to raise_error(described_class::Error, /at most 1/)
      expect(listing.reload.status).to eq("sold")
    end
  end
end
