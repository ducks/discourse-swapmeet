# frozen_string_literal: true

class SwapmeetListingSerializer < ApplicationSerializer
  attributes :price_cents,
             :price,
             :currency,
             :area,
             :status,
             :posted_at,
             :expires_at,
             :renewed_at,
             :closed_at

  def price
    DiscourseSwapmeet.format_price(object.price_cents)
  end

  # Renewing reposts a listing, so lists date it from the renewal.
  def posted_at
    object.renewed_at || object.created_at
  end
end
