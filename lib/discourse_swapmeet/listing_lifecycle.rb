# frozen_string_literal: true

module DiscourseSwapmeet
  # Status transitions for a listing. Sold and expired listings close their
  # topic; renewing reopens it (which bumps) or, for an active listing, bumps
  # it directly so it rises in latest like a fresh post.
  class ListingLifecycle
    class Error < StandardError
    end

    def initialize(listing, user)
      @listing = listing
      @topic = listing.topic
      @user = user
    end

    def self.renewable_at(listing)
      (listing.renewed_at || listing.created_at) + SiteSetting.swapmeet_renew_after_days.days
    end

    def mark_sold!
      raise Error, I18n.t("swapmeet.errors.already_sold") if @listing.status == "sold"
      close!("sold")
    end

    def expire!
      close!("expired")
    end

    def renew!
      case @listing.status
      when "active"
        if Time.zone.now < self.class.renewable_at(@listing)
          raise Error, I18n.t("swapmeet.errors.renew_too_soon")
        end
        # A moderator closed this one; renewing must not undo that.
        raise Error, I18n.t("swapmeet.errors.topic_closed") if @topic.closed?
      else
        DiscourseSwapmeet::ListingLimit.check!(@topic.user)
      end

      now = Time.zone.now
      SwapmeetListing.transaction do
        @listing.update!(
          status: "active",
          expires_at: now + SiteSetting.swapmeet_listing_days.days,
          renewed_at: now,
          closed_at: nil,
        )
        if @topic.closed?
          @topic.update_status("closed", false, @user, silent: true)
        else
          @topic.update_columns(bumped_at: now)
        end
      end
      @listing
    end

    private

    def close!(status)
      SwapmeetListing.transaction do
        @listing.update!(status: status, closed_at: Time.zone.now)
        @topic.update_status("closed", true, @user, silent: true) if !@topic.closed?
      end
      @listing
    end
  end
end
