# frozen_string_literal: true

class SwapmeetListing < ActiveRecord::Base
  STATUSES = %w[active sold expired].freeze
  MAX_PRICE_CENTS = 100_000_000_000

  belongs_to :topic

  validates :topic_id, uniqueness: true
  validates :status, inclusion: { in: STATUSES }
  validates :currency, format: { with: /\A[A-Z]{3}\z/ }
  validates :area, length: { maximum: 100 }
  validates :price_cents,
            numericality: {
              only_integer: true,
              greater_than_or_equal_to: 0,
              less_than: MAX_PRICE_CENTS,
            },
            allow_nil: true
  validates :expires_at, presence: true

  scope :active, -> { where(status: "active") }

  def free?
    price_cents == 0
  end
end

# == Schema Information
#
# Table name: swapmeet_listings
#
#  id          :bigint           not null, primary key
#  area        :string(100)
#  closed_at   :datetime
#  currency    :string(3)        not null
#  expires_at  :datetime         not null
#  price_cents :bigint
#  renewed_at  :datetime
#  status      :string(20)       default("active"), not null
#  created_at  :datetime         not null
#  updated_at  :datetime         not null
#  topic_id    :bigint           not null
#
# Indexes
#
#  index_swapmeet_listings_on_status_and_expires_at  (status,expires_at)
#  index_swapmeet_listings_on_topic_id               (topic_id) UNIQUE
#
# Foreign Keys
#
#  fk_rails_...  (topic_id => topics.id) ON DELETE => cascade
#
