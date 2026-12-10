# frozen_string_literal: true

class CreateSwapmeetDigestPreferences < ActiveRecord::Migration[7.2]
  def change
    create_table :swapmeet_digest_preferences do |t|
      t.bigint :user_id, null: false
      t.boolean :enabled, null: false, default: true
      t.datetime :last_sent_at
      t.timestamps
    end

    add_index :swapmeet_digest_preferences, :user_id, unique: true
    add_foreign_key :swapmeet_digest_preferences, :users, on_delete: :cascade
  end
end
