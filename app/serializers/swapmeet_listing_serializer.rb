# frozen_string_literal: true

class SwapmeetListingSerializer < ApplicationSerializer
  attributes :price_cents, :currency, :area, :status, :expires_at, :closed_at
end
