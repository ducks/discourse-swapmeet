# frozen_string_literal: true

RSpec.describe DiscourseSwapmeet::ListingsController do
  fab!(:seller) { Fabricate(:user, refresh_auto_groups: true) }
  fab!(:buyer) { Fabricate(:user, refresh_auto_groups: true) }
  fab!(:moderator)
  fab!(:topic) { Fabricate(:topic, user: seller) }
  fab!(:plain_topic) { Fabricate(:topic, user: seller) }

  let!(:listing) { SwapmeetListing.create!(topic:, currency: "USD", expires_at: 30.days.from_now) }

  describe "POST /swapmeet/listings/:topic_id/sold" do
    it "lets the seller mark it sold and returns the listing with permissions" do
      sign_in(seller)
      post "/swapmeet/listings/#{topic.id}/sold.json"

      expect(response.status).to eq(200)
      expect(response.parsed_body).to include(
        "status" => "sold",
        "can_mark_sold" => false,
        "can_renew" => true,
      )
      expect(topic.reload).to be_closed
    end

    it "lets a moderator mark it sold" do
      sign_in(moderator)
      post "/swapmeet/listings/#{topic.id}/sold.json"
      expect(response.status).to eq(200)
    end

    it "refuses other users and anonymous visitors" do
      sign_in(buyer)
      post "/swapmeet/listings/#{topic.id}/sold.json"
      expect(response.status).to eq(403)

      sign_out
      post "/swapmeet/listings/#{topic.id}/sold.json"
      expect(response.status).to eq(403)
      expect(listing.reload.status).to eq("active")
    end

    it "404s for topics without a listing" do
      sign_in(seller)
      post "/swapmeet/listings/#{plain_topic.id}/sold.json"
      expect(response.status).to eq(404)
    end
  end

  describe "POST /swapmeet/listings/:topic_id/renew" do
    it "returns a 422 with the reason when renewing too soon" do
      sign_in(seller)
      post "/swapmeet/listings/#{topic.id}/renew.json"

      expect(response.status).to eq(422)
      expect(response.parsed_body["errors"]).to contain_exactly(
        I18n.t("swapmeet.errors.renew_too_soon"),
      )
    end

    it "relists a sold listing" do
      sign_in(seller)
      post "/swapmeet/listings/#{topic.id}/sold.json"
      post "/swapmeet/listings/#{topic.id}/renew.json"

      expect(response.status).to eq(200)
      expect(response.parsed_body["status"]).to eq("active")
      expect(topic.reload).not_to be_closed
    end
  end
end
