import Component from "@glimmer/component";
import { action, get } from "@ember/object";
import { service } from "@ember/service";
import routeAction from "discourse/helpers/route-action";
import { getAbsoluteURL } from "discourse/lib/get-url";
import DButton from "discourse/ui-kit/d-button";
import { i18n } from "discourse-i18n";
import SwapmeetListingActions from "../../components/swapmeet-listing-actions.gjs";
import SwapmeetPrice from "../../components/swapmeet-price.gjs";
import SwapmeetStatus from "../../components/swapmeet-status.gjs";
import { formatDate } from "../../lib/swapmeet.js";

export default class SwapmeetListingHeader extends Component {
  @service composer;
  @service currentUser;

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

  <template>
    {{#if this.listing}}
      <div class="swapmeet-listing-header">
        <SwapmeetPrice @listing={{this.listing}} />
        {{#if this.listing.area}}
          <span class="swapmeet-area">{{this.listing.area}}</span>
        {{/if}}
        <SwapmeetStatus @listing={{this.listing}} />
        {{#if this.listing.posted_at}}
          <span class="swapmeet-posted-on">
            {{i18n
              "swapmeet.posted_on"
              date=(formatDate this.listing.posted_at)
            }}
          </span>
        {{/if}}
        {{#if (eq this.listing.status "active")}}
          <span class="swapmeet-expires">
            {{i18n
              "swapmeet.expires_on"
              date=(formatDate this.listing.expires_at)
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
          <SwapmeetListingActions
            @listing={{this.listing}}
            @topic={{this.topic}}
          />
        </span>
      </div>
    {{/if}}
  </template>
}
