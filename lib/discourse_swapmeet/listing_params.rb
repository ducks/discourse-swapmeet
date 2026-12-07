# frozen_string_literal: true

module DiscourseSwapmeet
  # Parses and validates the composer's swapmeet_* params into listing
  # attributes. Only keys present in the input appear in #attributes, so
  # edits can update one field without clobbering the others. With
  # creating: true, a missing area is an error when areas are configured.
  class ListingParams
    PRICE_FORMAT = /\A\d{1,9}(\.\d{1,2})?\z/
    THOUSANDS_FORMAT = /\A\d{1,3}(,\d{3})+(\.\d{1,2})?\z/

    attr_reader :errors, :attributes

    def initialize(params, creating: false)
      @params = params.to_h.with_indifferent_access
      @creating = creating
      @errors = []
      @attributes = {}
      parse_price if @params.key?(:swapmeet_price)
      parse_area if @params.key?(:swapmeet_area) || @creating
    end

    def valid?
      errors.empty?
    end

    private

    def parse_price
      raw = @params[:swapmeet_price].to_s.strip.delete_prefix("$")
      raw = raw.delete(",") if raw.match?(THOUSANDS_FORMAT)
      if raw.empty?
        @attributes[:price_cents] = nil
      elsif raw.match?(PRICE_FORMAT)
        dollars, cents = raw.split(".")
        @attributes[:price_cents] = dollars.to_i * 100 + cents.to_s.ljust(2, "0").to_i
      else
        @errors << I18n.t("swapmeet.errors.invalid_price")
      end
    end

    def parse_area
      area = @params[:swapmeet_area].to_s.strip.presence
      areas = DiscourseSwapmeet.areas

      if area.nil?
        @errors << I18n.t("swapmeet.errors.area_required") if @creating && areas.any?
      elsif area.length > 100
        @errors << I18n.t("swapmeet.errors.area_too_long")
      elsif areas.any? && areas.exclude?(area)
        @errors << I18n.t("swapmeet.errors.unknown_area")
      end

      @attributes[:area] = area if @errors.empty?
    end
  end
end
