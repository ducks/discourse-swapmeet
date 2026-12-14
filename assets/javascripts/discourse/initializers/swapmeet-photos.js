import { get } from "@ember/object";
import { withPluginApi } from "discourse/lib/plugin-api";
import { buildPhotoStrip } from "../lib/swapmeet-photos.js";

export default {
  name: "swapmeet-photos",

  initialize() {
    withPluginApi((api) => {
      api.decorateCookedElement(
        (element, helper) => {
          // No helper in the composer preview: leave the draft as written.
          const post = helper?.model;
          if (
            post?.post_number !== 1 ||
            !get(post, "topic.swapmeet_listing")
          ) {
            return;
          }
          buildPhotoStrip(element);
        },
        { id: "swapmeet-photos" }
      );
    });
  },
};
