# frozen_string_literal: true

class SwapmeetListingSerializer < ApplicationSerializer
  attributes :price_cents, :price, :currency, :area, :status, :expires_at, :renewed_at, :closed_at

  # Amount in the form the composer accepts back: "40" or "40.50".
  def price
    return nil if object.price_cents.nil?
    dollars, cents = object.price_cents.divmod(100)
    cents.zero? ? dollars.to_s : format("%d.%02d", dollars, cents)
  end
end
