import Component from "@glimmer/component";
import { service } from "@ember/service";
import SwapmeetGallery from "../../components/swapmeet-gallery.gjs";
import { isListingCategory } from "../../lib/swapmeet.js";

// Wrapper connector: replaces the topic list with the gallery when the
// viewer picked it in a listing category, otherwise renders the core list.
export default class SwapmeetGalleryArea extends Component {
  @service site;
  @service siteSettings;
  @service swapmeetView;

  get showGallery() {
    return (
      this.swapmeetView.isGallery &&
      isListingCategory(
        this.site,
        this.siteSettings,
        this.args.outletArgs.category?.id
      )
    );
  }

  <template>
    {{#if this.showGallery}}
      <SwapmeetGallery @list={{@outletArgs.model.list}} />
    {{else}}
      {{yield}}
    {{/if}}
  </template>
}
