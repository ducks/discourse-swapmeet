import SwapmeetPrice from "../../components/swapmeet-price.gjs";
import SwapmeetStatus from "../../components/swapmeet-status.gjs";

const SwapmeetListingBadge = <template>
  {{#if @outletArgs.topic.swapmeet_listing}}
    {{#let @outletArgs.topic.swapmeet_listing as |listing|}}
      <span class="swapmeet-listing-badge">
        <SwapmeetPrice @listing={{listing}} />
        {{#if listing.area}}
          <span class="swapmeet-area">{{listing.area}}</span>
        {{/if}}
        <SwapmeetStatus @listing={{listing}} />
      </span>
    {{/let}}
  {{/if}}
</template>;

export default SwapmeetListingBadge;
