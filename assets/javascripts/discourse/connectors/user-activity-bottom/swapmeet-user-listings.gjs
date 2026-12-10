import Component from "@glimmer/component";
import { LinkTo } from "@ember/routing";
import { service } from "@ember/service";
import dIcon from "discourse/ui-kit/helpers/d-icon";
import { i18n } from "discourse-i18n";

export default class SwapmeetUserListings extends Component {
  @service currentUser;

  get viewingSelf() {
    return (
      this.currentUser && this.currentUser.id === this.args.outletArgs.model?.id
    );
  }

  <template>
    <li class="user-nav__activity-swapmeet-listings">
      <LinkTo @route="userActivity.swapmeetListings">
        {{dIcon "tag" aria-hidden="true"}}
        {{i18n "swapmeet.user_listings.title"}}
      </LinkTo>
    </li>
    {{#if this.viewingSelf}}
      <li class="user-nav__activity-swapmeet-saved-searches">
        <LinkTo @route="userActivity.swapmeetSavedSearches">
          {{dIcon "bell" aria-hidden="true"}}
          {{i18n "swapmeet.saved_searches.title"}}
        </LinkTo>
      </li>
    {{/if}}
  </template>
}
