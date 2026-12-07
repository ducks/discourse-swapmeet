import { concat } from "@ember/helper";
import { i18n } from "discourse-i18n";

const SwapmeetStatus = <template>
  {{#unless (eq @listing.status "active")}}
    <span class="swapmeet-status --{{@listing.status}}">
      {{i18n (concat "swapmeet.status." @listing.status)}}
    </span>
  {{/unless}}
</template>;

export default SwapmeetStatus;
