# frozen_string_literal: true

# Per-user state for the saved search digest email. No row means the
# defaults: enabled, never sent.
class SwapmeetDigestPreference < ActiveRecord::Base
  belongs_to :user

  def self.enabled_for?(user)
    where(user_id: user.id).pick(:enabled) != false
  end

  def self.set_enabled!(user, enabled)
    find_or_initialize_by(user_id: user.id).update!(enabled:)
  end
end

# == Schema Information
#
# Table name: swapmeet_digest_preferences
#
#  id           :bigint           not null, primary key
#  enabled      :boolean          default(TRUE), not null
#  last_sent_at :datetime
#  created_at   :datetime         not null
#  updated_at   :datetime         not null
#  user_id      :bigint           not null
#
# Indexes
#
#  index_swapmeet_digest_preferences_on_user_id  (user_id) UNIQUE
#
# Foreign Keys
#
#  fk_rails_...  (user_id => users.id) ON DELETE => cascade
#
