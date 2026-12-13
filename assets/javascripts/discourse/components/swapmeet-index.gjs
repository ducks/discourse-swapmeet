import Component from "@glimmer/component";
import { tracked } from "@glimmer/tracking";
import { fn } from "@ember/helper";
import { on } from "@ember/modifier";
import { action } from "@ember/object";
import { service } from "@ember/service";
import Category from "discourse/models/category";
import { i18n } from "discourse-i18n";
import { listingAreas } from "../lib/swapmeet.js";

// The classifieds front page as a directory: per configured category, a
// rail with posting, search and area links, and columns of sections with
// their subsections and active listing counts.
export default class SwapmeetIndex extends Component {
  @service composer;
  @service currentUser;
  @service router;
  @service siteSettings;

  @tracked query = "";

  get groups() {
    return this.args.groups || [];
  }

  get areas() {
    return listingAreas(this.siteSettings);
  }

  areaUrl(group, area) {
    return `${group.url}?swapmeet_area=${encodeURIComponent(area)}`;
  }

  @action
  updateQuery(event) {
    this.query = event.target.value;
  }

  @action
  search(group, event) {
    event.preventDefault();
    const term = this.query.trim();
    if (!term) {
      return;
    }
    const category = Category.findById(group.id);
    const scope = category ? ` #${Category.slugFor(category, ":")}` : "";
    this.router.transitionTo("full-page-search", {
      queryParams: { q: `${term}${scope}` },
    });
  }

  @action
  postListing(group, event) {
    event.preventDefault();
    if (!this.currentUser) {
      this.router.transitionTo("login");
      return;
    }
    this.composer.openNewTopic({ category: Category.findById(group.id) });
  }

  <template>
    <div class="swapmeet-index">
      {{#each this.groups as |group|}}
        <section class="swapmeet-index__group">
          <aside class="swapmeet-index__rail">
            <h1 class="swapmeet-index__title">
              <a href={{group.url}}>{{group.name}}</a>
            </h1>
            <a
              class="swapmeet-index__post"
              href={{group.url}}
              {{on "click" (fn this.postListing group)}}
            >{{i18n "swapmeet.index.post"}}</a>
            <form
              class="swapmeet-index__search"
              {{on "submit" (fn this.search group)}}
            >
              <input
                aria-label={{i18n "swapmeet.index.search"}}
                name="q"
                placeholder={{i18n "swapmeet.index.search"}}
                type="search"
                value={{this.query}}
                {{on "input" this.updateQuery}}
              />
            </form>
            {{#if this.areas.length}}
              <h2 class="swapmeet-index__rail-heading">
                {{i18n "swapmeet.index.areas"}}
              </h2>
              <ul class="swapmeet-index__areas">
                {{#each this.areas as |area|}}
                  <li><a href={{this.areaUrl group area}}>{{area}}</a></li>
                {{/each}}
              </ul>
            {{/if}}
          </aside>

          <div class="swapmeet-index__directory">
            {{#each group.sections as |section|}}
              <div class="swapmeet-section" data-category-id={{section.id}}>
                <h2 class="swapmeet-section__name">
                  <a href={{section.url}}>{{section.name}}</a>
                  <span class="swapmeet-section__count">{{section.count}}</span>
                </h2>
                {{#if section.subsections.length}}
                  <ul class="swapmeet-section__subsections">
                    {{#each section.subsections as |sub|}}
                      <li data-category-id={{sub.id}}>
                        <a href={{sub.url}}>{{sub.name}}</a>
                        <span
                          class="swapmeet-section__count"
                        >{{sub.count}}</span>
                      </li>
                    {{/each}}
                  </ul>
                {{/if}}
              </div>
            {{/each}}
          </div>
        </section>
      {{/each}}
    </div>
  </template>
}
