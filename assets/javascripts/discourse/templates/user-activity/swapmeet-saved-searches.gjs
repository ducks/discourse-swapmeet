import SwapmeetSavedSearches from "../../components/swapmeet-saved-searches.gjs";

export default <template>
  <SwapmeetSavedSearches
    @digestEnabled={{@model.digest_enabled}}
    @searches={{@model.saved_searches}}
  />
</template>;
