# frozen_string_literal: true

class CreateSwapmeetListings < ActiveRecord::Migration[7.2]
  def change
    create_table :swapmeet_listings do |t|
      t.bigint :topic_id, null: false
      # nil = price not stated, 0 = free
      t.bigint :price_cents
      t.string :currency, limit: 3, null: false
      t.string :area, limit: 100
      t.string :status, limit: 20, null: false, default: "active"
      t.datetime :expires_at, null: false
      t.datetime :closed_at
      t.timestamps
    end

    add_index :swapmeet_listings, :topic_id, unique: true
    add_index :swapmeet_listings, %i[status expires_at]
    add_foreign_key :swapmeet_listings, :topics, on_delete: :cascade
    add_check_constraint :swapmeet_listings,
                         "status IN ('active', 'sold', 'expired')",
                         name: "swapmeet_listings_status_check"
    add_check_constraint :swapmeet_listings,
                         "price_cents IS NULL OR price_cents >= 0",
                         name: "swapmeet_listings_price_check"
  end
end
