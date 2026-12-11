# frozen_string_literal: true

RSpec.describe "Swapmeet listing flags" do
  fab!(:user) { Fabricate(:user, trust_level: TrustLevel[1], refresh_auto_groups: true) }
  fab!(:seller) { Fabricate(:user, trust_level: TrustLevel[2], refresh_auto_groups: true) }
  fab!(:swapmeet) { Fabricate(:category, name: "Swapmeet") }
  fab!(:listing_topic) { Fabricate(:topic, user: seller, category: swapmeet) }
  fab!(:listing_post) { Fabricate(:post, topic: listing_topic, user: seller) }
  fab!(:other_post) { Fabricate(:post, user: seller) }

  let(:topic_page) { PageObjects::Pages::Topic.new }
  let(:flag_modal) { PageObjects::Modals::Flag.new }

  before do
    SiteSetting.swapmeet_categories = swapmeet.id.to_s
    SiteSetting.post_menu_hidden_items = ""
    DiscourseSwapmeet::ProhibitedFlag.seed!
    SwapmeetListing.create!(topic: listing_topic, currency: "USD", expires_at: 30.days.from_now)
    sign_in(user)
  end

  def flag_key
    Flag.find(DiscourseSwapmeet::ProhibitedFlag.id).name_key
  end

  it "offers the prohibited item flag on listings only" do
    topic_page.visit_topic(other_post.topic)
    topic_page.click_post_action_button(other_post, :flag)
    expect(flag_modal).to be_open
    expect(page).to have_css("#radio_spam")
    expect(page).to have_no_css("#radio_#{flag_key}")
    flag_modal.close

    topic_page.visit_topic(listing_topic)
    topic_page.click_post_action_button(listing_post, :flag)
    expect(page).to have_css("#radio_#{flag_key}")
    flag_modal.choose_type(flag_key)
    flag_modal.confirm_flag

    expect(page).to have_no_css(".flag-modal")
    expect(
      PostAction.where(
        post_id: listing_post.id,
        user_id: user.id,
        post_action_type_id: DiscourseSwapmeet::ProhibitedFlag.id,
      ),
    ).to exist
  end
end
