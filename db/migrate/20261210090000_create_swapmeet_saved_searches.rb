# frozen_string_literal: true

class CreateSwapmeetSavedSearches < ActiveRecord::Migration[7.2]
  def change
    create_table :swapmeet_saved_searches do |t|
      t.bigint :user_id, null: false
      t.bigint :category_id, null: false
      t.bigint :min_price_cents
      t.bigint :max_price_cents
      t.string :area, limit: 100
      t.timestamps
    end

    add_index :swapmeet_saved_searches, :user_id
    add_index :swapmeet_saved_searches, :category_id
    add_foreign_key :swapmeet_saved_searches, :users, on_delete: :cascade
    add_foreign_key :swapmeet_saved_searches, :categories, on_delete: :cascade
  end
end
