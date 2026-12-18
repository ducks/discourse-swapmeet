import { withPluginApi } from "discourse/lib/plugin-api";

// The Listings and Saved searches tabs come from the user-activity-bottom
// connector.
export default {
  name: "swapmeet-user-listings",

  initialize() {
    withPluginApi((api) => {
      api.replaceIcon("notification.swapmeet.saved_search_match", "bell");
    });
  },
};
