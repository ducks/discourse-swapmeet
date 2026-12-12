import Component from "@glimmer/component";
import { tracked } from "@glimmer/tracking";
import { fn } from "@ember/helper";
import { on } from "@ember/modifier";
import { action } from "@ember/object";
import { service } from "@ember/service";
import Category from "discourse/models/category";
import DButton from "discourse/ui-kit/d-button";
import { i18n } from "discourse-i18n";
import SwapmeetPrice from "./swapmeet-price.gjs";

// Section grid: every section of every configured category, each with its
// newest listings, so a visitor can scan everything from one page.
export default class SwapmeetIndex extends Component {
  @service composer;
  @service currentUser;
  @service router;

  @tracked query = "";

  get groups() {
    return this.args.groups || [];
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
  postListing(group) {
    return this.composer.openNewTopic({
      category: Category.findById(group.id),
    });
  }

  <template>
    <div class="swapmeet-index">
      {{#each this.groups as |group|}}
        <section class="swapmeet-index__group">
          <header class="swapmeet-index__header">
            <h1 class="swapmeet-index__title">
              <a href={{group.url}}>{{group.name}}</a>
            </h1>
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
            {{#if this.currentUser}}
              <DButton
                class="btn-primary swapmeet-index__post"
                @action={{fn this.postListing group}}
                @icon="plus"
                @label="swapmeet.index.post"
              />
            {{/if}}
          </header>

          <div class="swapmeet-index__sections">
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
                {{#if section.latest.length}}
                  <ul class="swapmeet-section__latest">
                    {{#each section.latest as |item|}}
                      <li>
                        <a href={{item.url}}>{{item.title}}</a>
                        <SwapmeetPrice @listing={{item.listing}} />
                      </li>
                    {{/each}}
                  </ul>
                  <a class="swapmeet-section__all" href={{section.url}}>
                    {{i18n "swapmeet.index.see_all" count=section.count}}
                  </a>
                {{else}}
                  <p class="swapmeet-section__empty">
                    {{i18n "swapmeet.index.empty"}}
                  </p>
                {{/if}}
              </div>
            {{/each}}
          </div>
        </section>
      {{/each}}
    </div>
  </template>
}
