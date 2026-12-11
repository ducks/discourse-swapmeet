import { ajax } from "discourse/lib/ajax";
import DiscourseRoute from "discourse/routes/discourse";
import { i18n } from "discourse-i18n";

export default class SwapmeetIndexRoute extends DiscourseRoute {
  model() {
    return ajax("/swapmeet/sections.json");
  }

  titleToken() {
    return i18n("swapmeet.index.title");
  }
}
