import Component from "@glimmer/component";
import { tracked } from "@glimmer/tracking";
import { fn } from "@ember/helper";
import { on } from "@ember/modifier";
import { action } from "@ember/object";
import { service } from "@ember/service";
import { ajax } from "discourse/lib/ajax";
import { popupAjaxError } from "discourse/lib/ajax-error";
import Category from "discourse/models/category";
import DButton from "discourse/ui-kit/d-button";
import dCategoryBadge from "discourse/ui-kit/helpers/d-category-badge";
import { i18n } from "discourse-i18n";
import { describeSearch } from "../lib/swapmeet.js";

export default class SwapmeetSavedSearches extends Component {
  @service siteSettings;

  @tracked searches = this.args.searches || [];
  @tracked digestOverride = null;

  get digestEnabled() {
    return this.digestOverride ?? this.args.digestEnabled;
  }

  get rows() {
    return this.searches.map((search) => ({
      search,
      category: Category.findById(search.category_id),
      summary: describeSearch(search, this.siteSettings.swapmeet_currency),
    }));
  }

  @action
  async toggleDigest(event) {
    const enabled = event.target.checked;
    try {
      const result = await ajax("/swapmeet/saved_searches/digest", {
        type: "PUT",
        data: { enabled },
      });
      this.digestOverride = result.digest_enabled;
    } catch (e) {
      event.target.checked = !enabled;
      popupAjaxError(e);
    }
  }

  @action
  async remove(search) {
    try {
      await ajax(`/swapmeet/saved_searches/${search.id}`, { type: "DELETE" });
      this.searches = this.searches.filter((s) => s.id !== search.id);
    } catch (e) {
      popupAjaxError(e);
    }
  }

  <template>
    <div class="swapmeet-saved-searches">
      <p class="swapmeet-saved-searches__about">
        {{i18n "swapmeet.saved_searches.about"}}
      </p>
      {{#if this.siteSettings.swapmeet_saved_search_digest}}
        <label class="swapmeet-saved-searches__digest">
          <input
            checked={{this.digestEnabled}}
            type="checkbox"
            {{on "change" this.toggleDigest}}
          />
          {{i18n "swapmeet.saved_searches.digest"}}
        </label>
      {{/if}}
      {{#if this.rows.length}}
        <ul>
          {{#each this.rows as |row|}}
            <li
              class="swapmeet-saved-search"
              data-search-id={{row.search.id}}
            >
              <a class="swapmeet-saved-search__link" href={{row.search.url}}>
                {{#if row.category}}
                  {{dCategoryBadge row.category}}
                {{/if}}
                <span class="swapmeet-saved-search__summary">
                  {{row.summary}}
                </span>
              </a>
              <DButton
                class="btn-flat swapmeet-saved-search-delete"
                @action={{fn this.remove row.search}}
                @icon="trash-can"
                @title="swapmeet.saved_searches.delete"
              />
            </li>
          {{/each}}
        </ul>
      {{else}}
        <p class="swapmeet-saved-searches__empty">
          {{i18n "swapmeet.saved_searches.empty"}}
        </p>
      {{/if}}
    </div>
  </template>
}
