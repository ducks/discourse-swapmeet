# frozen_string_literal: true

RSpec.describe DiscourseSwapmeet::ListingParams do
  def price(raw)
    described_class.new({ swapmeet_price: raw })
  end

  describe "price" do
    it "parses dollars, cents, a leading $, and thousands separators" do
      expect(price("40").attributes).to eq(price_cents: 4000)
      expect(price("40.5").attributes).to eq(price_cents: 4050)
      expect(price("$40.05").attributes).to eq(price_cents: 4005)
      expect(price("1,200.50").attributes).to eq(price_cents: 120_050)
    end

    it "treats 0 as free and blank as not stated" do
      expect(price("0").attributes).to eq(price_cents: 0)
      expect(price("").attributes).to eq(price_cents: nil)
    end

    it "rejects negatives, junk, sub-cent amounts, and ambiguous commas" do
      %w[-5 abc 40.505 40,50 1,20].each do |raw|
        expect(price(raw)).not_to be_valid, "expected #{raw.inspect} to be rejected"
      end
    end

    it "leaves price out of the attributes when the param is absent" do
      expect(described_class.new({ swapmeet_area: "Downtown" }).attributes).not_to have_key(
        :price_cents,
      )
    end
  end

  describe "area" do
    it "accepts free text when no areas are configured" do
      expect(described_class.new({ swapmeet_area: " Anywhere " }).attributes).to eq(
        area: "Anywhere",
      )
    end

    context "with configured areas" do
      before { SiteSetting.swapmeet_areas = "Downtown|Eastside" }

      it "accepts a configured area and rejects others" do
        expect(described_class.new({ swapmeet_area: "Eastside" })).to be_valid
        expect(described_class.new({ swapmeet_area: "Westside" })).not_to be_valid
      end

      it "requires an area only when creating" do
        expect(described_class.new({}, creating: true).errors).to contain_exactly(
          I18n.t("swapmeet.errors.area_required"),
        )
        expect(described_class.new({})).to be_valid
      end
    end
  end
end
