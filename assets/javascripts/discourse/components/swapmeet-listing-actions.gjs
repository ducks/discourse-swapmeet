import Component from "@glimmer/component";
import { tracked } from "@glimmer/tracking";
import { action } from "@ember/object";
import { service } from "@ember/service";
import { ajax } from "discourse/lib/ajax";
import { popupAjaxError } from "discourse/lib/ajax-error";
import DButton from "discourse/ui-kit/d-button";

// Mark sold / renew / relist for a seller or moderator. Shown on the topic
// page header and on the seller's listings page.
export default class SwapmeetListingActions extends Component {
  @service router;

  @tracked saving = false;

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
        `/swapmeet/listings/${this.args.topic.id}/${kind}`,
        { type: "POST" }
      );
      this.args.topic.set("swapmeet_listing", listing);
      // Pick up the topic's closed state, the small-action post, or the
      // list's new order.
      this.router.refresh();
    } catch (e) {
      popupAjaxError(e);
    } finally {
      this.saving = false;
    }
  }

  <template>
    {{#if @listing.can_mark_sold}}
      <DButton
        class="btn-default swapmeet-mark-sold"
        @action={{this.markSold}}
        @disabled={{this.saving}}
        @icon="check"
        @label="swapmeet.mark_sold"
      />
    {{/if}}
    {{#if @listing.can_renew}}
      <DButton
        class="btn-default swapmeet-renew"
        @action={{this.renew}}
        @disabled={{this.saving}}
        @icon="arrows-rotate"
        @label={{if
          (eq @listing.status "active")
          "swapmeet.renew"
          "swapmeet.relist"
        }}
      />
    {{/if}}
  </template>
}
