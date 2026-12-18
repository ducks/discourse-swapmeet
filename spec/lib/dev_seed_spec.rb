# frozen_string_literal: true

require_relative "../../lib/discourse_swapmeet/dev_seed"

RSpec.describe DiscourseSwapmeet::DevSeed do
  let(:total) { described_class.leaves.sum { |_, _, listings| listings.size } }

  it "creates listings in every section through the normal post path" do
    seed = described_class.new.run!

    expect(seed.created).to eq(total)
    parent = Category.find(SiteSetting.swapmeet_categories_map.first)
    expect(parent.name).to eq(described_class::PARENT_NAME)
    expect(DiscourseSwapmeet.areas).to eq(described_class::DEFAULT_AREAS)

    sections = Category.where(parent_category_id: parent.id).pluck(:name)
    expect(sections).to match_array(described_class::SECTIONS.keys)

    for_sale = Category.find_by!(name: "For sale", parent_category_id: parent.id)
    expect(Category.where(parent_category_id: for_sale.id).pluck(:name)).to match_array(
      described_class::SECTIONS["For sale"].keys,
    )
    expect(SiteSetting.max_category_nesting).to eq(3)
    jobs = Category.find_by!(name: "Jobs", parent_category_id: parent.id)
    expect(SiteSetting.swapmeet_private_reply_categories_map).to eq([jobs.id])

    expect(SwapmeetListing.count).to eq(total)
    expect(SwapmeetListing.distinct.pluck(:status)).to match_array(%w[active sold expired])
    expect(SwapmeetListing.where(price_cents: 0)).to exist
    expect(SwapmeetListing.where(price_cents: nil)).to exist
    expect(SwapmeetListing.where(area: nil)).not_to exist

    expired = SwapmeetListing.where(status: "expired").includes(:topic)
    expect(expired.map { |listing| listing.topic.closed }).to all(eq(true))
    expect(SwapmeetListing.active.where("expires_at <= ?", Time.zone.now)).not_to exist
  end

  it "attaches each seed photo as its listing's topic image" do
    described_class.new.run!

    described_class::PHOTOS.each_key do |title|
      expect(Topic.find_by!(title:).image_upload).to be_present, title
    end
  end

  it "credits every committed seed photo" do
    credits = File.read(File.join(described_class::PHOTO_DIR, "CREDITS.md"))
    files = Dir.children(described_class::PHOTO_DIR) - ["CREDITS.md"]

    expect(files).to match_array(described_class::PHOTOS.values)
    files.each { |file| expect(credits).to include(file) }
  end

  it "skips listings that already exist when run again" do
    described_class.new.run!
    seed = described_class.new.run!

    expect(seed.created).to eq(0)
    expect(seed.skipped).to eq(total)
    expect(SwapmeetListing.count).to eq(total)
  end

  it "puts sections under an already configured listing category" do
    existing = Fabricate(:category, name: "Swapmeet")
    SiteSetting.swapmeet_categories = existing.id.to_s
    SiteSetting.swapmeet_areas = "North|South"

    described_class.new.run!

    expect(SiteSetting.swapmeet_categories_map).to eq([existing.id])
    expect(Category.where(parent_category_id: existing.id).count).to eq(
      described_class::SECTIONS.size,
    )
    expect(SwapmeetListing.distinct.pluck(:area)).to match_array(%w[North South])
  end
end
