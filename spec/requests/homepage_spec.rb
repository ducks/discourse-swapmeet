# frozen_string_literal: true

RSpec.describe "Swapmeet as the homepage" do
  fab!(:user)
  fab!(:classifieds) { Fabricate(:category, name: "Classifieds") }

  let(:crawler_request) { ActionDispatch::TestRequest.create("HTTP_USER_AGENT" => "Googlebot") }

  before do
    SiteSetting.swapmeet_categories = classifieds.id.to_s
    SiteSetting.top_menu = "latest|new|top|categories"
    SiteSetting.default_homepage = "swapmeet"
  end

  it "resolves to swapmeet for users and anonymous visitors" do
    expect(HomepageHelper.resolve(nil, user)).to eq("swapmeet")
    expect(HomepageHelper.resolve(nil, nil)).to eq("swapmeet")
  end

  it "sends the client the front page path" do
    serialized = SiteSerializer.new(Site.new(user.guardian), scope: user.guardian, root: false)

    expect(serialized.as_json[:homepage_options]).to include(
      id: "swapmeet",
      path: "/swapmeet",
      server_side: false,
    )
  end

  it "renders the app at the root path" do
    SiteSetting.has_login_hint = false
    sign_in(user)

    get "/"

    expect(response.status).to eq(200)
    expect(response.body).to include('<meta name="discourse_current_homepage" content="swapmeet">')
  end

  it "gives crawlers the regular homepage" do
    expect(HomepageHelper.resolve(crawler_request, nil)).to eq("latest")
  end

  it "is only offered once listing categories are configured" do
    expect(HomepageSiteSetting.choices).to include("swapmeet")

    SiteSetting.swapmeet_categories = ""

    expect(HomepageSiteSetting.choices).not_to include("swapmeet")
    expect(HomepageHelper.resolve(nil, user)).to eq("latest")
  end
end
