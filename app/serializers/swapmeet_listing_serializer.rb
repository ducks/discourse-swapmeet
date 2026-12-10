# frozen_string_literal: true

class SwapmeetListingSerializer < ApplicationSerializer
  attributes :price_cents, :price, :currency, :area, :status, :expires_at, :renewed_at, :closed_at

  def price
    DiscourseSwapmeet.format_price(object.price_cents)
  end
end
