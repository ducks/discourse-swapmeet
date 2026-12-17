import { formatPosted } from "../../lib/swapmeet.js";

// Phone rows lead with the posting date instead of the last poster's avatar,
// like the desktop rows' date column.
const SwapmeetMobilePosted = <template>
  {{#if @outletArgs.topic.swapmeet_listing.posted_at}}
    <time
      class="swapmeet-mobile-posted"
      datetime={{@outletArgs.topic.swapmeet_listing.posted_at}}
    >{{formatPosted @outletArgs.topic.swapmeet_listing.posted_at}}</time>
  {{else}}
    {{yield}}
  {{/if}}
</template>;

export default SwapmeetMobilePosted;
