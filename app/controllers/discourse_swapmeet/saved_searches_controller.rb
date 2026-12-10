# frozen_string_literal: true

module DiscourseSwapmeet
  class SavedSearchesController < ::ApplicationController
    requires_plugin PLUGIN_NAME
    before_action :ensure_logged_in

    def index
      searches =
        SwapmeetSavedSearch.where(user: current_user).includes(:category).order(:created_at)
      render json: {
               saved_searches: serialize_data(searches, SwapmeetSavedSearchSerializer),
               digest_enabled: SwapmeetDigestPreference.enabled_for?(current_user),
             }
    end

    def create
      category = Category.find_by(id: params[:category_id])
      guardian.ensure_can_see_category!(category)
      raise Discourse::InvalidParameters.new(:category_id) if !listing_category?(category)

      limit = SiteSetting.swapmeet_max_saved_searches
      if SwapmeetSavedSearch.where(user: current_user).count >= limit
        return(
          render_json_error(
            I18n.t("swapmeet.errors.too_many_saved_searches", count: limit),
            status: 422,
          )
        )
      end

      errors = []
      min = parse_price(:swapmeet_min_price, errors)
      max = parse_price(:swapmeet_max_price, errors)
      area = parse_area(errors)
      return render_json_error(errors.uniq, status: 422) if errors.any?

      search =
        SwapmeetSavedSearch.new(
          user: current_user,
          category:,
          min_price_cents: min,
          max_price_cents: max,
          area:,
        )
      if search.save
        render_serialized(search, SwapmeetSavedSearchSerializer, root: false)
      else
        render_json_error(search)
      end
    end

    def digest
      enabled = params.require(:enabled).to_s == "true"
      SwapmeetDigestPreference.set_enabled!(current_user, enabled)
      render json: { digest_enabled: enabled }
    end

    def destroy
      search = SwapmeetSavedSearch.find_by(id: params[:id], user: current_user)
      raise Discourse::NotFound if search.nil?
      search.destroy!
      render json: success_json
    end

    private

    def listing_category?(category)
      DiscourseSwapmeet.listing_category?(category.id)
    end

    def parse_price(key, errors)
      raw = params[key].to_s.strip
      return nil if raw.empty?
      parsed = ListingParams.new({ swapmeet_price: raw })
      errors.concat(parsed.errors)
      parsed.attributes[:price_cents]
    end

    def parse_area(errors)
      raw = params[:swapmeet_area].to_s.strip
      return nil if raw.empty?
      parsed = ListingParams.new({ swapmeet_area: raw })
      errors.concat(parsed.errors)
      parsed.attributes[:area]
    end
  end
end
