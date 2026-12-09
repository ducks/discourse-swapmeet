import { LinkTo } from "@ember/routing";
import dIcon from "discourse/ui-kit/helpers/d-icon";
import { i18n } from "discourse-i18n";

const SwapmeetUserListings = <template>
  <li class="user-nav__activity-swapmeet-listings">
    <LinkTo @route="userActivity.swapmeetListings">
      {{dIcon "tag" aria-hidden="true"}}
      {{i18n "swapmeet.user_listings.title"}}
    </LinkTo>
  </li>
</template>;

export default SwapmeetUserListings;
