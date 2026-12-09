import UserAction from "discourse/models/user-action";
import UserTopicListRoute from "discourse/routes/user-topic-list";
import { i18n } from "discourse-i18n";

export default class UserActivitySwapmeetListings extends UserTopicListRoute {
  userActionType = UserAction.TYPES.topics;

  async model(params = {}) {
    const username = this.modelFor("user").get("username_lower");
    const model = await this.store.findFiltered("topicList", {
      filter: `topics/created-by/${username}`,
      params: { ...params, swapmeet_listings_only: true },
    });
    model.set("emptyState", this.emptyState());
    return model;
  }

  emptyState() {
    const user = this.modelFor("user");
    const title = this.isCurrentUser(user)
      ? i18n("swapmeet.user_listings.empty_self")
      : i18n("swapmeet.user_listings.empty_others", {
          username: user.username,
        });
    return { title, body: "" };
  }

  titleToken() {
    return i18n("swapmeet.user_listings.title");
  }
}
