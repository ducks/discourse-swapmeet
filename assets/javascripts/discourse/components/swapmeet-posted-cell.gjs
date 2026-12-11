import { formatPosted } from "../lib/swapmeet.js";

export const SwapmeetPostedHeaderCell = <template>
  <th class="topic-list-data swapmeet-posted"></th>
</template>;

export const SwapmeetPostedItemCell = <template>
  <td class="topic-list-data swapmeet-posted">
    {{#if @topic.swapmeet_listing.posted_at}}
      <time datetime={{@topic.swapmeet_listing.posted_at}}>
        {{formatPosted @topic.swapmeet_listing.posted_at}}
      </time>
    {{/if}}
  </td>
</template>;
