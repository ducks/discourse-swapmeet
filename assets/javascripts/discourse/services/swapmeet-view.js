import { tracked } from "@glimmer/tracking";
import Service, { service } from "@ember/service";

const KEY = "swapmeet_view";
export const VIEWS = ["list", "gallery"];

// List or gallery for listing categories, remembered per browser.
export default class SwapmeetView extends Service {
  @service keyValueStore;

  @tracked mode = this.#stored();

  get isGallery() {
    return this.mode === "gallery";
  }

  set(mode) {
    if (VIEWS.includes(mode)) {
      this.mode = mode;
      this.keyValueStore.set({ key: KEY, value: mode });
    }
  }

  #stored() {
    const stored = this.keyValueStore.get(KEY);
    return VIEWS.includes(stored) ? stored : "list";
  }
}
