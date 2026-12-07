# frozen_string_literal: true

RSpec.describe "Swapmeet browse filters" do
  fab!(:user)
  fab!(:swapmeet) { Fabricate(:category, name: "Swapmeet") }
  fab!(:other, :category)

  def listing(title, price_cents, status: "active")
    topic = Fabricate(:topic, category: swapmeet, title: "#{title} for sale here")
    Fabricate(:post, topic:)
    SwapmeetListing.create!(
      topic:,
      price_cents:,
      status:,
      area: "Eastside",
      currency: "USD",
      expires_at: 30.days.from_now,
    )
    topic
  end

  fab!(:couch) { listing("Leather couch", 30_000) }
  fab!(:lamp) { listing("Brass lamp", 4_000) }
  fab!(:desk) { listing("Standing desk", 20_000, status: "sold") }

  let(:topic_list) { PageObjects::Components::TopicList.new }

  before do
    SiteSetting.swapmeet_categories = swapmeet.id.to_s
    sign_in(user)
  end

  it "filters and sorts a listing category from the filter bar" do
    visit("/c/#{swapmeet.slug}/#{swapmeet.id}")
    expect(topic_list).to have_topic(couch)
    expect(topic_list).to have_topic(lamp)
    expect(topic_list).to have_no_topic(desk)

    find(".swapmeet-filter-price input[name='swapmeet_min_price']").fill_in(with: "100")
    find(".swapmeet-filter-apply").click

    expect(page).to have_current_path(/swapmeet_min_price=100/)
    expect(topic_list).to have_no_topic(lamp)
    expect(topic_list).to have_topic(couch)

    find(".swapmeet-filter-reset").click
    find(".swapmeet-filter-status select").select("Sold")
    find(".swapmeet-filter-apply").click
    expect(topic_list).to have_topic(desk)
    expect(topic_list).to have_no_topic(couch)

    find(".swapmeet-filter-status select").select("Active")
    find(".swapmeet-filter-sort select").select("Price: low to high")
    find(".swapmeet-filter-apply").click
    expect(page).to have_current_path(/order=swapmeet_price/)
    titles = all(".topic-list-item .raw-topic-link").map(&:text)
    expect(titles.index { _1.include?("Brass lamp") }).to be <
      titles.index { _1.include?("Leather couch") }
  end

  it "does not show the filter bar on other categories" do
    visit("/c/#{other.slug}/#{other.id}")
    expect(page).to have_css(".topic-list, .no-topics-footer, .empty-state", wait: 5)
    expect(page).to have_no_css(".swapmeet-filters")
  end
end
