# frozen_string_literal: true

class SwapmeetSavedSearch < ActiveRecord::Base
  belongs_to :user
  belongs_to :category

  validates :area, length: { maximum: 100 }
  validates :min_price_cents,
            :max_price_cents,
            numericality: {
              only_integer: true,
              greater_than_or_equal_to: 0,
            },
            allow_nil: true
  validate :price_range_in_order

  # Searches a new listing satisfies, using the same rules as the filter bar:
  # the search's category is the listing's category or its parent, an
  # unpriced listing only matches searches without a price range, and area is
  # exact when areas are configured, a substring otherwise.
  def self.matching(listing)
    topic = listing.topic
    category_ids = [topic.category_id, topic.category&.parent_category_id].compact
    searches = where(category_id: category_ids).where.not(user_id: topic.user_id)

    price = listing.price_cents
    searches =
      if price.nil?
        searches.where(min_price_cents: nil, max_price_cents: nil)
      else
        searches.where("min_price_cents IS NULL OR min_price_cents <= ?", price).where(
          "max_price_cents IS NULL OR max_price_cents >= ?",
          price,
        )
      end

    area = listing.area.to_s
    if DiscourseSwapmeet.areas.any?
      searches.where("area IS NULL OR area = ?", area)
    else
      searches.where("area IS NULL OR strpos(lower(?), lower(area)) > 0", area)
    end
  end

  private

  def price_range_in_order
    return if min_price_cents.nil? || max_price_cents.nil?
    return if min_price_cents <= max_price_cents
    errors.add(:base, I18n.t("swapmeet.errors.price_range_order"))
  end
end

# == Schema Information
#
# Table name: swapmeet_saved_searches
#
#  id              :bigint           not null, primary key
#  area            :string(100)
#  max_price_cents :bigint
#  min_price_cents :bigint
#  created_at      :datetime         not null
#  updated_at      :datetime         not null
#  category_id     :bigint           not null
#  user_id         :bigint           not null
#
# Indexes
#
#  index_swapmeet_saved_searches_on_category_id  (category_id)
#  index_swapmeet_saved_searches_on_user_id      (user_id)
#
# Foreign Keys
#
#  fk_rails_...  (category_id => categories.id) ON DELETE => cascade
#  fk_rails_...  (user_id => users.id) ON DELETE => cascade
#
