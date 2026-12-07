# frozen_string_literal: true

module DiscourseSwapmeet
  class ListingsController < ::ApplicationController
    requires_plugin PLUGIN_NAME
    before_action :ensure_logged_in

    def sold
      transition(&:mark_sold!)
    end

    def renew
      transition(&:renew!)
    end

    private

    def transition
      topic = Topic.find_by(id: params[:topic_id])
      guardian.ensure_can_see!(topic)
      listing = SwapmeetListing.find_by(topic_id: topic.id)
      raise Discourse::NotFound if listing.nil?
      raise Discourse::InvalidAccess if !DiscourseSwapmeet.can_manage?(guardian, topic)

      yield ListingLifecycle.new(listing, current_user)
      render json: DiscourseSwapmeet.serialize_listing(listing.reload, guardian)
    rescue ListingLifecycle::Error => e
      render_json_error(e.message, status: 422)
    end
  end
end
