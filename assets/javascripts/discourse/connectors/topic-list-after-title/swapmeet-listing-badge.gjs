import Component from "@glimmer/component";
import { get } from "@ember/object";
import { service } from "@ember/service";
import { i18n } from "discourse-i18n";
import SwapmeetListingActions from "../../components/swapmeet-listing-actions.gjs";
import SwapmeetPrice from "../../components/swapmeet-price.gjs";
import SwapmeetStatus from "../../components/swapmeet-status.gjs";
import { formatExpiry } from "../../lib/swapmeet.js";

export default class SwapmeetListingBadge extends Component {
  @service router;

  get listing() {
    return get(this.args.outletArgs.topic, "swapmeet_listing");
  }

  // Sold/renew buttons only on a user's listings page, not every list.
  get showActions() {
    return this.router.currentRouteName === "userActivity.swapmeetListings";
  }

  <template>
    {{#if this.listing}}
      <span class="swapmeet-listing-badge">
        <SwapmeetPrice @listing={{this.listing}} />
        {{#if this.listing.area}}
          <span class="swapmeet-area">{{this.listing.area}}</span>
        {{/if}}
        <SwapmeetStatus @listing={{this.listing}} />
        {{#if this.showActions}}
          {{#if (eq this.listing.status "active")}}
            <span class="swapmeet-expires">
              {{i18n
                "swapmeet.expires_on"
                date=(formatExpiry this.listing.expires_at)
              }}
            </span>
          {{/if}}
          <span class="swapmeet-list-actions">
            <SwapmeetListingActions
              @listing={{this.listing}}
              @topic={{@outletArgs.topic}}
            />
          </span>
        {{/if}}
      </span>
    {{/if}}
  </template>
}
