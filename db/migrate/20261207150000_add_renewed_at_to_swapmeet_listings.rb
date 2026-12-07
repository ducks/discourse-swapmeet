# frozen_string_literal: true

class AddRenewedAtToSwapmeetListings < ActiveRecord::Migration[7.2]
  def change
    add_column :swapmeet_listings, :renewed_at, :datetime
  end
end
