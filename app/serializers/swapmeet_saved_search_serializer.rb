# frozen_string_literal: true

class SwapmeetSavedSearchSerializer < ApplicationSerializer
  attributes :id,
             :category_id,
             :min_price_cents,
             :max_price_cents,
             :min_price,
             :max_price,
             :area,
             :url,
             :created_at

  def min_price
    DiscourseSwapmeet.format_price(object.min_price_cents)
  end

  def max_price
    DiscourseSwapmeet.format_price(object.max_price_cents)
  end

  # The filtered category list this search was saved from.
  def url
    query = {
      swapmeet_min_price: min_price,
      swapmeet_max_price: max_price,
      swapmeet_area: object.area,
    }.compact
    query.empty? ? object.category.url : "#{object.category.url}?#{query.to_query}"
  end
end
