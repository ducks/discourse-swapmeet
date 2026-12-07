import Component from "@glimmer/component";
import { on } from "@ember/modifier";
import { action } from "@ember/object";
import { service } from "@ember/service";
import { i18n } from "discourse-i18n";
import { isListingCategory, listingAreas } from "../../lib/swapmeet.js";

export default class SwapmeetFields extends Component {
  static shouldRender(args) {
    return Boolean(args.model?.creatingTopic || args.model?.editingFirstPost);
  }

  @service site;
  @service siteSettings;

  get composer() {
    return this.args.outletArgs.model;
  }

  get isListing() {
    return isListingCategory(
      this.site,
      this.siteSettings,
      this.composer.categoryId
    );
  }

  get areas() {
    return listingAreas(this.siteSettings);
  }

  @action
  setPrice(event) {
    this.composer.set("swapmeet_price", event.target.value);
  }

  @action
  setArea(event) {
    this.composer.set("swapmeet_area", event.target.value);
  }

  <template>
    {{#if this.isListing}}
      <div class="swapmeet-composer-fields">
        <label class="swapmeet-composer-price">
          {{i18n "swapmeet.composer.price"}}
          <input
            inputmode="decimal"
            placeholder={{i18n "swapmeet.composer.price_placeholder"}}
            type="text"
            value={{this.composer.swapmeet_price}}
            {{on "input" this.setPrice}}
          />
        </label>
        <label class="swapmeet-composer-area">
          {{i18n "swapmeet.composer.area"}}
          {{#if this.areas.length}}
            <select {{on "change" this.setArea}}>
              <option value="">{{i18n "swapmeet.composer.pick_area"}}</option>
              {{#each this.areas as |area|}}
                <option
                  selected={{eq area this.composer.swapmeet_area}}
                  value={{area}}
                >{{area}}</option>
              {{/each}}
            </select>
          {{else}}
            <input
              maxlength="100"
              placeholder={{i18n "swapmeet.composer.area_placeholder"}}
              type="text"
              value={{this.composer.swapmeet_area}}
              {{on "input" this.setArea}}
            />
          {{/if}}
        </label>
      </div>
    {{/if}}
  </template>
}
