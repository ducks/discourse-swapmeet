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
      api.addUserNavSidebarLink("activity", {
        name: "activity-swapmeet-saved-searches",
        route: "userActivity.swapmeetSavedSearches",
        label: "swapmeet.saved_searches.title",
        icon: "bell",
        displayed: ({ currentUser, user }) =>
          currentUser && currentUser.id === user?.id,
      });
      api.replaceIcon("notification.swapmeet.saved_search_match", "bell");
    });
  },
};
