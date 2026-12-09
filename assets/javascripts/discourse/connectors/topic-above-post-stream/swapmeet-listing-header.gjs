import Component from "@glimmer/component";
import { tracked } from "@glimmer/tracking";
import { action, get } from "@ember/object";
import { service } from "@ember/service";
import routeAction from "discourse/helpers/route-action";
import { ajax } from "discourse/lib/ajax";
import { popupAjaxError } from "discourse/lib/ajax-error";
import { getAbsoluteURL } from "discourse/lib/get-url";
import DButton from "discourse/ui-kit/d-button";
import { i18n } from "discourse-i18n";
import SwapmeetPrice from "../../components/swapmeet-price.gjs";
import SwapmeetStatus from "../../components/swapmeet-status.gjs";
import { formatExpiry } from "../../lib/swapmeet.js";

export default class SwapmeetListingHeader extends Component {
  @service composer;
  @service currentUser;
  @service router;

  @tracked saving = false;

  get topic() {
    return this.args.outletArgs.model;
  }

  get listing() {
    // get() so the classic Topic model property is autotracked.
    return get(this.topic, "swapmeet_listing");
  }

  // Logged-out visitors get the button too, as a nudge to log in.
  get showLoginToReply() {
    return (
      !this.currentUser &&
      this.listing.status === "active" &&
      !get(this.topic, "closed")
    );
  }

  @action
  replyToSeller() {
    const title = get(this.topic, "title");
    return this.composer.openNewMessage({
      recipients: get(this.topic, "details.created_by.username"),
      title: i18n("swapmeet.reply_title", { title }),
      body: i18n("swapmeet.reply_body", {
        url: getAbsoluteURL(get(this.topic, "url")),
      }),
    });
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
          {{#if this.listing.can_contact_seller}}
            <DButton
              class="btn-primary swapmeet-reply-to-seller"
              @action={{this.replyToSeller}}
              @icon="envelope"
              @label="swapmeet.reply_to_seller"
            />
          {{else if this.showLoginToReply}}
            <DButton
              class="btn-primary swapmeet-reply-to-seller"
              @action={{routeAction "showLogin"}}
              @icon="envelope"
              @label="swapmeet.reply_to_seller"
            />
          {{/if}}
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
