
import { i18n } from "discourse-i18n";
import SwapmeetPrice from "../../components/swapmeet-price.gjs";
import SwapmeetStatus from "../../components/swapmeet-status.gjs";
import { formatExpiry } from "../../lib/swapmeet.js";

const SwapmeetListingHeader = <template>
  {{#if @outletArgs.model.swapmeet_listing}}
    {{#let @outletArgs.model.swapmeet_listing as |listing|}}
      <div class="swapmeet-listing-header">
        <SwapmeetPrice @listing={{listing}} />
        {{#if listing.area}}
          <span class="swapmeet-area">{{listing.area}}</span>
        {{/if}}
        <SwapmeetStatus @listing={{listing}} />
        {{#if (eq listing.status "active")}}
          <span class="swapmeet-expires">
            {{i18n "swapmeet.expires_on" date=(formatExpiry listing.expires_at)}}
          </span>
        {{/if}}
      </div>
    {{/let}}
  {{/if}}
</template>;

export default SwapmeetListingHeader;
