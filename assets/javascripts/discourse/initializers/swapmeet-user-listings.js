import { withPluginApi } from "discourse/lib/plugin-api";

export default {
  name: "swapmeet-user-listings",

  initialize() {
    withPluginApi((api) => {
      api.addUserNavSidebarLink("activity", {
        name: "activity-swapmeet-listings",
        route: "userActivity.swapmeetListings",
        label: "swapmeet.user_listings.title",
        icon: "tag",
      });
    });
  },
};
