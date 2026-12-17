import Component from "@glimmer/component";
import { tracked } from "@glimmer/tracking";
import { fn } from "@ember/helper";
import { on } from "@ember/modifier";
import { action } from "@ember/object";
import { service } from "@ember/service";
import { ajax } from "discourse/lib/ajax";
import { popupAjaxError } from "discourse/lib/ajax-error";
import DButton from "discourse/ui-kit/d-button";
import dConcatClass from "discourse/ui-kit/helpers/d-concat-class";
import { i18n } from "discourse-i18n";
import {
  isListingCategory,
  listingAreas,
  PRICE_ORDER,
} from "../../lib/swapmeet.js";

const STATUSES = ["active", "sold", "expired", "all"];
const SORTS = ["latest", "price_asc", "price_desc"];

export default class SwapmeetFilters extends Component {
  @service currentUser;
  @service router;
  @service site;
  @service siteSettings;
  @service swapmeetView;
  @service toasts;

  @tracked minPrice = this.queryParams.swapmeet_min_price || "";
  @tracked maxPrice = this.queryParams.swapmeet_max_price || "";
  @tracked area = this.queryParams.swapmeet_area || "";
  @tracked status = this.queryParams.swapmeet_status || "active";
  @tracked sort = this.currentSort;
  @tracked savingSearch = false;
  // Phones get the fields behind a toggle, open when a filter is in use.
  @tracked filtersOpen = !this.site.mobileView || this.filtered;

  get filtered() {
    return (
      !!(this.minPrice || this.maxPrice || this.area) ||
      this.status !== "active" ||
      this.sort !== "latest"
    );
  }

  get queryParams() {
    return this.router.currentRoute?.queryParams || {};
  }

  get currentSort() {
    if (this.queryParams.order !== PRICE_ORDER) {
      return "latest";
    }
    return this.queryParams.ascending === "true" ? "price_asc" : "price_desc";
  }

  get show() {
    return isListingCategory(
      this.site,
      this.siteSettings,
      this.args.outletArgs.category?.id
    );
  }

  get areas() {
    return listingAreas(this.siteSettings);
  }

  get statusOptions() {
    return STATUSES.map((value) => ({
      value,
      label: i18n(`swapmeet.filters.status.${value}`),
      selected: value === this.status,
    }));
  }

  get sortOptions() {
    return SORTS.map((value) => ({
      value,
      label: i18n(`swapmeet.filters.sort.${value}`),
      selected: value === this.sort,
    }));
  }

  get areaOptions() {
    return this.areas.map((value) => ({
      value,
      selected: value === this.area,
    }));
  }

  @action
  update(field, event) {
    this[field] = event.target.value;
  }

  @action
  apply(event) {
    event?.preventDefault();
    const priceSort = this.sort !== "latest";
    this.router.transitionTo({
      queryParams: {
        swapmeet_min_price: this.minPrice.trim() || null,
        swapmeet_max_price: this.maxPrice.trim() || null,
        swapmeet_area: this.area.trim() || null,
        swapmeet_status: this.status === "active" ? null : this.status,
        order: priceSort ? PRICE_ORDER : null,
        ascending: this.sort === "price_asc" ? "true" : null,
      },
    });
  }

  // Saves what the list currently shows (the applied URL params), not
  // unsubmitted edits in the form.
  @action
  async saveSearch() {
    const qp = this.queryParams;
    this.savingSearch = true;
    try {
      await ajax("/swapmeet/saved_searches", {
        type: "POST",
        data: {
          category_id: this.args.outletArgs.category.id,
          swapmeet_min_price: qp.swapmeet_min_price,
          swapmeet_max_price: qp.swapmeet_max_price,
          swapmeet_area: qp.swapmeet_area,
        },
      });
      this.toasts.success({
        duration: "short",
        data: { message: i18n("swapmeet.saved_searches.saved") },
      });
    } catch (e) {
      popupAjaxError(e);
    } finally {
      this.savingSearch = false;
    }
  }

  @action
  setView(mode) {
    this.swapmeetView.set(mode);
  }

  @action
  reset() {
    this.minPrice = "";
    this.maxPrice = "";
    this.area = "";
    this.status = "active";
    this.sort = "latest";
    this.apply();
  }

  @action
  toggleFilters() {
    this.filtersOpen = !this.filtersOpen;
  }

  <template>
    {{#if this.show}}
      <form class="swapmeet-filters" {{on "submit" this.apply}}>
        {{#if this.site.mobileView}}
          <DButton
            class="btn-default swapmeet-filters-toggle"
            @action={{this.toggleFilters}}
            @ariaExpanded={{this.filtersOpen}}
            @icon={{if this.filtersOpen "chevron-up" "sliders"}}
            @label="swapmeet.filters.toggle"
          />
        {{/if}}
        {{#if this.filtersOpen}}
        <div class="swapmeet-filter-price" role="group">
          <span>{{i18n "swapmeet.filters.price"}}</span>
          <input
            aria-label={{i18n "swapmeet.filters.min_label"}}
            inputmode="decimal"
            name="swapmeet_min_price"
            placeholder={{i18n "swapmeet.filters.min"}}
            type="text"
            value={{this.minPrice}}
            {{on "input" (fn this.update "minPrice")}}
          />
          <span>-</span>
          <input
            aria-label={{i18n "swapmeet.filters.max_label"}}
            inputmode="decimal"
            name="swapmeet_max_price"
            placeholder={{i18n "swapmeet.filters.max"}}
            type="text"
            value={{this.maxPrice}}
            {{on "input" (fn this.update "maxPrice")}}
          />
        </div>
        <label class="swapmeet-filter-area">
          {{i18n "swapmeet.composer.area"}}
          {{#if this.areas.length}}
            <select name="swapmeet_area" {{on "change" (fn this.update "area")}}>
              <option value="">{{i18n "swapmeet.filters.any_area"}}</option>
              {{#each this.areaOptions as |choice|}}
                <option
                  selected={{choice.selected}}
                  value={{choice.value}}
                >{{choice.value}}</option>
              {{/each}}
            </select>
          {{else}}
            <input
              name="swapmeet_area"
              placeholder={{i18n "swapmeet.filters.any_area"}}
              type="text"
              value={{this.area}}
              {{on "input" (fn this.update "area")}}
            />
          {{/if}}
        </label>
        <label class="swapmeet-filter-status">
          {{i18n "swapmeet.filters.show"}}
          <select
            name="swapmeet_status"
            {{on "change" (fn this.update "status")}}
          >
            {{#each this.statusOptions as |choice|}}
              <option
                selected={{choice.selected}}
                value={{choice.value}}
              >{{choice.label}}</option>
            {{/each}}
          </select>
        </label>
        <label class="swapmeet-filter-sort">
          {{i18n "swapmeet.filters.sort_by"}}
          <select name="swapmeet_sort" {{on "change" (fn this.update "sort")}}>
            {{#each this.sortOptions as |choice|}}
              <option
                selected={{choice.selected}}
                value={{choice.value}}
              >{{choice.label}}</option>
            {{/each}}
          </select>
        </label>
        <DButton
          class="btn-primary swapmeet-filter-apply"
          @label="swapmeet.filters.apply"
          @type="submit"
        />
        <DButton
          class="btn-flat swapmeet-filter-reset"
          @action={{this.reset}}
          @label="swapmeet.filters.reset"
        />
        {{#if this.currentUser}}
          <DButton
            class="btn-flat swapmeet-save-search"
            @action={{this.saveSearch}}
            @disabled={{this.savingSearch}}
            @icon="bell"
            @label="swapmeet.saved_searches.save"
          />
        {{/if}}
        {{/if}}
        <span class="swapmeet-view-toggle">
          <DButton
            class={{dConcatClass
              "btn-flat swapmeet-view-list"
              (if this.swapmeetView.isGallery "" "--active")
            }}
            @action={{fn this.setView "list"}}
            @icon="list"
            @title="swapmeet.gallery.list_view"
          />
          <DButton
            class={{dConcatClass
              "btn-flat swapmeet-view-gallery"
              (if this.swapmeetView.isGallery "--active")
            }}
            @action={{fn this.setView "gallery"}}
            @icon="table-cells"
            @title="swapmeet.gallery.gallery_view"
          />
        </span>
      </form>
    {{/if}}
  </template>
}
