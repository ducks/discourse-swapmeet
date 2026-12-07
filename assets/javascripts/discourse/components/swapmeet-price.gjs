import { formatPrice } from "../lib/swapmeet.js";

const SwapmeetPrice = <template>
  {{#let (formatPrice @listing.price_cents @listing.currency) as |price|}}
    {{#if price}}
      <span class="swapmeet-price">{{price}}</span>
    {{/if}}
  {{/let}}
</template>;

export default SwapmeetPrice;
