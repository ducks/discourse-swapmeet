import { withPluginApi } from "discourse/lib/plugin-api";
import {
  SwapmeetPostedHeaderCell,
  SwapmeetPostedItemCell,
} from "../components/swapmeet-posted-cell.gjs";
import { isListingCategory } from "../lib/swapmeet.js";

// Listing categories get classifieds rows: posting date, then the title with
// price and area. Replies, views, posters and activity mean little for a
// listing, so those columns go.
const DROPPED = ["posters", "replies", "likes", "op-likes", "views", "activity"];

export default {
  name: "swapmeet-rows",

  initialize(owner) {
    const site = owner.lookup("service:site");
    const siteSettings = owner.lookup("service:site-settings");

    withPluginApi((api) => {
      api.registerValueTransformer(
        "topic-list-columns",
        ({ value: columns, context }) => {
          if (!isListingCategory(site, siteSettings, context.category?.id)) {
            return columns;
          }
          DROPPED.forEach((key) => columns.delete(key));
          columns.add(
            "swapmeet-posted",
            { header: SwapmeetPostedHeaderCell, item: SwapmeetPostedItemCell },
            { before: "topic" }
          );
          return columns;
        }
      );

      api.registerValueTransformer(
        "topic-list-item-class",
        ({ value: classes, context }) => {
          if (context.topic?.swapmeet_listing) {
            classes.push("swapmeet-row");
          }
          return classes;
        }
      );
    });
  },
};
