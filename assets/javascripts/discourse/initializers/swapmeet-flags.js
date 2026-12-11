import { withPluginApi } from "discourse/lib/plugin-api";

// The transformer gets no post, so the topic being viewed decides: the flag
// is offered on posts of a listing topic and nowhere else.
function currentTopic(router) {
  let route = router.currentRoute;
  while (route && route.name !== "topic") {
    route = route.parent;
  }
  return route?.attributes;
}

export default {
  name: "swapmeet-flags",

  initialize(owner) {
    const site = owner.lookup("service:site");
    const router = owner.lookup("service:router");

    withPluginApi((api) => {
      api.registerValueTransformer(
        "post-flag-available-flags",
        ({ value: flags }) => {
          const flagId = site.swapmeet_prohibited_flag_id;
          if (!flagId || currentTopic(router)?.swapmeet_listing) {
            return flags;
          }
          return flags.filter((flag) => flag.id !== flagId);
        }
      );
    });
  },
};
