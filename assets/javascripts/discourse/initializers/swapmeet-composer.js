import { withPluginApi } from "discourse/lib/plugin-api";
import { LISTING_FIELDS } from "../lib/swapmeet.js";

export default {
  name: "swapmeet-composer",

  initialize() {
    withPluginApi((api) => {
      LISTING_FIELDS.forEach((field) => api.serializeOnCreate(field));

      // On edit the composer loads these from the topic, and sends them back
      // on PUT /t/:id where PostRevisor's tracked fields pick them up.
      //
      // Not registered with serializeToDraft: Composer#open resets draft
      // fields from opts after the edit prefill, which blanks them on edit.
      api.serializeToTopic("swapmeet_price", "topic.swapmeet_listing.price");
      api.serializeToTopic("swapmeet_area", "topic.swapmeet_listing.area");
    });
  },
};
