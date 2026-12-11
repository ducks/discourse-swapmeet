# frozen_string_literal: true

RSpec.describe DiscourseSwapmeet::FlagThreshold do
  fab!(:seller) { Fabricate(:user, trust_level: TrustLevel[2], refresh_auto_groups: true) }
  fab!(:category)
  fab!(:topic) { Fabricate(:topic, user: seller, category:) }
  fab!(:op) { Fabricate(:post, topic:, user: seller) }
  fab!(:flaggers) do
    Fabricate.times(3, :user, trust_level: TrustLevel[1], refresh_auto_groups: true)
  end

  before do
    SiteSetting.swapmeet_categories = category.id.to_s
    SiteSetting.swapmeet_flags_to_hide = 3
    # Keep core's own score-based hiding out of the way.
    SiteSetting.hide_post_sensitivity = Reviewable.sensitivities[:disabled]
    DiscourseSwapmeet::ProhibitedFlag.seed!
    SwapmeetListing.create!(topic:, currency: "USD", expires_at: 30.days.from_now)
  end

  def flag(post, user, type = :spam)
    PostActionCreator.create(user, post, type)
  end

  def prohibited_flag(post, user)
    flag_name = Flag.find(DiscourseSwapmeet::ProhibitedFlag.id).name_key.to_sym
    flag(post, user, flag_name)
  end

  it "hides the listing once enough different users flag it" do
    Jobs.run_immediately!
    flag(op, flaggers[0])
    prohibited_flag(op, flaggers[1])
    expect(op.reload.hidden).to eq(false)

    prohibited_flag(op, flaggers[2])

    expect(op.reload.hidden).to eq(true)
    expect(topic.reload.visible).to eq(false)
    expect(
      Topic
        .where(subtype: TopicSubtype.system_message)
        .joins(:topic_allowed_users)
        .where(topic_allowed_users: { user_id: seller.id }),
    ).to exist
  end

  it "lists the listing again when a moderator disagrees with the flags" do
    flaggers.each { |user| flag(op, user) }
    described_class.check(op.reload)
    expect(topic.reload.visible).to eq(false)

    op.reload.reviewable_flag.perform(Fabricate(:moderator), :disagree)

    expect(op.reload.hidden).to eq(false)
    expect(topic.reload.visible).to eq(true)
  end

  it "ignores flags a moderator already disagreed with" do
    flaggers.first(2).each { |user| flag(op, user) }
    PostAction.where(post_id: op.id).update_all(disagreed_at: Time.zone.now)
    flag(op, flaggers[2])

    expect(described_class.check(op.reload)).to eq(false)
    expect(op.reload.hidden).to eq(false)
  end

  it "does nothing when the setting is 0" do
    SiteSetting.swapmeet_flags_to_hide = 0
    flaggers.each { |user| flag(op, user) }

    expect(described_class.check(op.reload)).to eq(false)
  end

  it "only applies to the first post of a listing" do
    reply = Fabricate(:post, topic:)
    flaggers.each { |user| flag(reply, user) }
    expect(described_class.check(reply.reload)).to eq(false)

    other_op = Fabricate(:post, topic: Fabricate(:topic, user: seller), user: seller)
    flaggers.each { |user| flag(other_op, user) }
    expect(described_class.check(other_op.reload)).to eq(false)
  end

  it "leaves staff listings to moderators" do
    seller.update!(moderator: true)
    flaggers.each { |user| flag(op, user) }

    expect(described_class.check(op.reload)).to eq(false)
  end

  it "stops the listing from offering contact to buyers once hidden" do
    flaggers.each { |user| flag(op, user) }
    described_class.check(op.reload)

    buyer = Fabricate(:user)
    expect(
      DiscourseSwapmeet.can_contact_seller?(Guardian.new(buyer), topic.reload.swapmeet_listing),
    ).to eq(false)
  end
end
