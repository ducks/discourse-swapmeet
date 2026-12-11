import { withPluginApi } from "discourse/lib/plugin-api";
import { i18n } from "discourse-i18n";

export default {
  name: "swapmeet-index",

  initialize(owner) {
    const siteSettings = owner.lookup("service:site-settings");
    if (!siteSettings.swapmeet_enabled || !siteSettings.swapmeet_categories) {
      return;
    }

    withPluginApi((api) => {
      api.addCommunitySectionLink({
        name: "swapmeet-index",
        route: "swapmeetIndex",
        text: i18n("swapmeet.index.title"),
        title: i18n("swapmeet.index.sidebar_title"),
        icon: "tag",
      });
    });
  },
};
