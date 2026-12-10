# frozen_string_literal: true

RSpec.describe "Swapmeet saved search digest unsubscribe" do
  fab!(:user)

  let(:key) do
    UnsubscribeKey.create_key_for(user, DiscourseSwapmeet::SavedSearchDigest::UNSUBSCRIBE_TYPE)
  end

  it "offers the digest checkbox on the unsubscribe page" do
    get "/email/unsubscribe/#{key}"
    expect(response.status).to eq(200)
    expect(response.body).to include("swapmeet_digest_off")
    expect(response.body).to include(I18n.t("swapmeet.unsubscribe.digest"))
  end

  it "turns the digest off without touching other email settings" do
    post "/email/unsubscribe/#{key}.json", params: { swapmeet_digest_off: "1" }

    expect(SwapmeetDigestPreference.enabled_for?(user)).to eq(false)
    expect(user.user_option.reload.email_level).not_to eq(UserOption.email_level_types[:never])
  end

  it "turns the digest off on one-click unsubscribe" do
    post "/email/unsubscribe/#{key}.json", params: { "List-Unsubscribe" => "One-Click" }
    expect(SwapmeetDigestPreference.enabled_for?(user)).to eq(false)
  end
end
