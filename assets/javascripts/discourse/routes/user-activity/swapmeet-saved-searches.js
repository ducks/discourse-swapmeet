import { service } from "@ember/service";
import { ajax } from "discourse/lib/ajax";
import DiscourseRoute from "discourse/routes/discourse";
import { i18n } from "discourse-i18n";

// Saved searches are private: only the owner's own profile has this tab.
export default class UserActivitySwapmeetSavedSearches extends DiscourseRoute {
  @service currentUser;
  @service router;

  beforeModel() {
    if (this.modelFor("user").id !== this.currentUser?.id) {
      this.router.replaceWith("userActivity");
    }
  }

  async model() {
    const result = await ajax("/swapmeet/saved_searches.json");
    return result.saved_searches;
  }

  titleToken() {
    return i18n("swapmeet.saved_searches.title");
  }
}
