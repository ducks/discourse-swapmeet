import Component from "@glimmer/component";
import { action, get } from "@ember/object";
import DButton from "discourse/ui-kit/d-button";
import { i18n } from "discourse-i18n";
import SwapmeetPrice from "./swapmeet-price.gjs";
import SwapmeetStatus from "./swapmeet-status.gjs";

export default class SwapmeetGallery extends Component {
  // Listings only: the category's "About" topic and any other plain topics
  // stay in the list view.
  get topics() {
    return (get(this.args.list, "topics") || []).filter(
      (topic) => topic.swapmeet_listing
    );
  }

  get canLoadMore() {
    return get(this.args.list, "canLoadMore");
  }

  get loadingMore() {
    return get(this.args.list, "loadingMore");
  }

  @action
  loadMore() {
    return this.args.list.loadMore();
  }

  <template>
    {{#if this.topics.length}}
      <ul class="swapmeet-gallery">
        {{#each this.topics as |topic|}}
          <li class="swapmeet-card" data-topic-id={{topic.id}}>
            <a class="swapmeet-card__link" href={{topic.url}}>
              <div class="swapmeet-card__image">
                {{#if topic.image_url}}
                  <img alt="" loading="lazy" src={{topic.image_url}} />
                {{else}}
                  <span class="swapmeet-card__no-image">
                    {{i18n "swapmeet.gallery.no_image"}}
                  </span>
                {{/if}}
              </div>
              <div class="swapmeet-card__body">
                {{#if topic.swapmeet_listing}}
                  <div class="swapmeet-card__meta">
                    <SwapmeetPrice @listing={{topic.swapmeet_listing}} />
                    <SwapmeetStatus @listing={{topic.swapmeet_listing}} />
                  </div>
                {{/if}}
                <span class="swapmeet-card__title">{{topic.title}}</span>
                {{#if topic.swapmeet_listing.area}}
                  <span class="swapmeet-area">{{topic.swapmeet_listing.area}}</span>
                {{/if}}
              </div>
            </a>
          </li>
        {{/each}}
      </ul>
      {{#if this.canLoadMore}}
        <div class="swapmeet-gallery__more">
          <DButton
            class="btn-default swapmeet-gallery-load-more"
            @action={{this.loadMore}}
            @disabled={{this.loadingMore}}
            @label="swapmeet.gallery.load_more"
          />
        </div>
      {{/if}}
    {{else}}
      <p class="swapmeet-gallery__empty">{{i18n "swapmeet.gallery.empty"}}</p>
    {{/if}}
  </template>
}
