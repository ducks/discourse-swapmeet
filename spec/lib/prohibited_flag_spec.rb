# frozen_string_literal: true

RSpec.describe DiscourseSwapmeet::ProhibitedFlag do
  # The test database may already have the flag from seeding.
  before do
    PluginStore.remove(DiscourseSwapmeet::PLUGIN_NAME, described_class::STORE_KEY)
    Flag.unscoped.where(name: described_class::NAME).destroy_all
  end

  it "creates a custom flag that counts toward auto-hide and remembers its id" do
    described_class.seed!

    flag = Flag.find(described_class.id)
    expect(flag.name).to eq("Prohibited item")
    expect(flag.applies_to).to eq(%w[Post])
    expect(flag.auto_action_type).to eq(true)
    expect(flag.notify_type).to eq(true)
    expect(PostActionType.auto_action_flag_types.values).to include(flag.id)
  end

  it "does not recreate the flag after an admin deletes it" do
    described_class.seed!
    Flag.find(described_class.id).destroy!

    described_class.seed!

    expect(Flag.unscoped.where(name: "Prohibited item")).to be_empty
  end

  it "adopts an existing custom flag with the same name" do
    existing =
      Flag.create!(
        name: "Prohibited item",
        description: "Made by an admin.",
        applies_to: %w[Post Topic],
        notify_type: true,
      )

    described_class.seed!

    expect(described_class.id).to eq(existing.id)
    expect(Flag.unscoped.where(name: "Prohibited item").count).to eq(1)
  end
end
