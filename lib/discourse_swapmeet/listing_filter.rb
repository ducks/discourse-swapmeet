# frozen_string_literal: true

module DiscourseSwapmeet
  # Topic list filtering by listing fields. Topics without a listing are kept
  # unless a price or area filter is set; listing categories drop their
  # About topics.
  # Inside listing categories, only active listings show unless
  # swapmeet_status asks for something else ("all", "sold", "expired").
  # swapmeet_listings_only=true drops non-listing topics, for a seller's
  # listings page built on the created-by list.
  module ListingFilter
    PARAMS = %i[
      swapmeet_min_price
      swapmeet_max_price
      swapmeet_area
      swapmeet_status
      swapmeet_listings_only
    ].freeze
    STATUSES = %w[all active sold expired].freeze
    PRICE_ORDER = "swapmeet_price"

    def self.apply(results, topic_query)
      opts = topic_query.options
      listings = SwapmeetListing.all
      narrowed = opts[:swapmeet_listings_only].to_s == "true"

      if (min = price_cents(opts[:swapmeet_min_price]))
        listings = listings.where("price_cents >= ?", min)
        narrowed = true
      end
      if (max = price_cents(opts[:swapmeet_max_price]))
        listings = listings.where("price_cents <= ?", max)
        narrowed = true
      end
      if (area = opts[:swapmeet_area].to_s.strip.presence)
        listings =
          if DiscourseSwapmeet.areas.any?
            listings.where(area: area)
          else
            listings.where("area ILIKE ?", "%#{ActiveRecord::Base.sanitize_sql_like(area)}%")
          end
        narrowed = true
      end

      status = opts[:swapmeet_status].presence_in(STATUSES)
      in_section = DiscourseSwapmeet.listing_category?(opts[:category_id])
      status ||= "active" if in_section

      # A section reads like a craigslist page: listings only. The About
      # topic keeps its own URL.
      results =
        results.where.not(id: Category.where.not(topic_id: nil).select(:topic_id)) if in_section

      if status && status != "all"
        if narrowed
          listings = listings.where(status: status)
        else
          results =
            results.where.not(id: SwapmeetListing.where.not(status: status).select(:topic_id))
        end
      end

      narrowed ? results.where(id: listings.select(:topic_id)) : results
    end

    def self.order(results, order, direction)
      return results if order != PRICE_ORDER

      results.order(Arel.sql(<<~SQL.squish))
        (SELECT price_cents FROM swapmeet_listings WHERE topic_id = topics.id)
        #{direction == "ASC" ? "ASC" : "DESC"} NULLS LAST, topics.bumped_at DESC
      SQL
    end

    def self.price_cents(raw)
      return nil if raw.blank?
      params = ListingParams.new({ swapmeet_price: raw })
      params.valid? ? params.attributes[:price_cents] : nil
    end
  end
end
