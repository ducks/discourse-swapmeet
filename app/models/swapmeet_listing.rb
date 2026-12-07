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
