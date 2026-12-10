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
