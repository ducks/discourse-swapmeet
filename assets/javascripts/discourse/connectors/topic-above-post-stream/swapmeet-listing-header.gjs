import Component from "@glimmer/component";
import { tracked } from "@glimmer/tracking";
import { action, get } from "@ember/object";
import { service } from "@ember/service";
import { ajax } from "discourse/lib/ajax";
import { popupAjaxError } from "discourse/lib/ajax-error";
import DButton from "discourse/ui-kit/d-button";
import { i18n } from "discourse-i18n";
import SwapmeetPrice from "../../components/swapmeet-price.gjs";
import SwapmeetStatus from "../../components/swapmeet-status.gjs";
import { formatExpiry } from "../../lib/swapmeet.js";

export default class SwapmeetListingHeader extends Component {
  @service router;

  @tracked saving = false;

  get topic() {
    return this.args.outletArgs.model;
  }

  get listing() {
    // get() so the classic Topic model property is autotracked.
    return get(this.topic, "swapmeet_listing");
  }

  @action
  markSold() {
    return this.transition("sold");
  }

  @action
  renew() {
    return this.transition("renew");
  }

  async transition(kind) {
    this.saving = true;
    try {
      const listing = await ajax(
        `/swapmeet/listings/${this.topic.id}/${kind}`,
        { type: "POST" }
      );
      this.topic.set("swapmeet_listing", listing);
      // Pick up the topic's closed state and the small-action post.
      this.router.refresh();
    } catch (e) {
      popupAjaxError(e);
    } finally {
      this.saving = false;
    }
  }

  <template>
    {{#if this.listing}}
      <div class="swapmeet-listing-header">
        <SwapmeetPrice @listing={{this.listing}} />
        {{#if this.listing.area}}
          <span class="swapmeet-area">{{this.listing.area}}</span>
        {{/if}}
        <SwapmeetStatus @listing={{this.listing}} />
        {{#if (eq this.listing.status "active")}}
          <span class="swapmeet-expires">
            {{i18n
              "swapmeet.expires_on"
              date=(formatExpiry this.listing.expires_at)
            }}
          </span>
        {{/if}}
        <span class="swapmeet-actions">
          {{#if this.listing.can_mark_sold}}
            <DButton
              class="btn-default swapmeet-mark-sold"
              @action={{this.markSold}}
              @disabled={{this.saving}}
              @icon="check"
              @label="swapmeet.mark_sold"
            />
          {{/if}}
          {{#if this.listing.can_renew}}
            <DButton
              class="btn-default swapmeet-renew"
              @action={{this.renew}}
              @disabled={{this.saving}}
              @icon="arrows-rotate"
              @label={{if
                (eq this.listing.status "active")
                "swapmeet.renew"
                "swapmeet.relist"
              }}
            />
          {{/if}}
        </span>
      </div>
    {{/if}}
  </template>
}
