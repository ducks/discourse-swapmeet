import Component from "@glimmer/component";
import { get } from "@ember/object";
import { i18n } from "discourse-i18n";
import { formatDate } from "../../lib/swapmeet.js";

// The small print under a posting: id, posted, updated, expires.
export default class SwapmeetPostingDetails extends Component {
  get topic() {
    return this.args.outletArgs.model;
  }

  get listing() {
    return get(this.topic, "swapmeet_listing");
  }

  <template>
    {{#if this.listing}}
      <div class="swapmeet-posting-details">
        <span class="swapmeet-posting-details__id">
          {{i18n "swapmeet.details.post_id" id=this.topic.id}}
        </span>
        <span class="swapmeet-posting-details__posted">
          {{i18n
            "swapmeet.details.posted"
            date=(formatDate this.topic.created_at)
          }}
        </span>
        {{#if this.listing.renewed_at}}
          <span class="swapmeet-posting-details__updated">
            {{i18n
              "swapmeet.details.updated"
              date=(formatDate this.listing.renewed_at)
            }}
          </span>
        {{/if}}
        {{#if (eq this.listing.status "active")}}
          <span class="swapmeet-posting-details__expires">
            {{i18n
              "swapmeet.details.expires"
              date=(formatDate this.listing.expires_at)
            }}
          </span>
        {{/if}}
      </div>
    {{/if}}
  </template>
}
