import Component from "@glimmer/component";
import { get } from "@ember/object";
import SwapmeetPrice from "../../components/swapmeet-price.gjs";
import SwapmeetStatus from "../../components/swapmeet-status.gjs";

// Craigslist's title line: "Title - $250 (Eastside)".
export default class SwapmeetListingTitle extends Component {
  get listing() {
    return get(this.args.outletArgs.model, "swapmeet_listing");
  }

  <template>
    {{#if this.listing}}
      <span class="swapmeet-listing-title">
        <SwapmeetPrice @listing={{this.listing}} />
        {{#if this.listing.area}}
          <span class="swapmeet-area">{{this.listing.area}}</span>
        {{/if}}
        <SwapmeetStatus @listing={{this.listing}} />
      </span>
    {{/if}}
  </template>
}
