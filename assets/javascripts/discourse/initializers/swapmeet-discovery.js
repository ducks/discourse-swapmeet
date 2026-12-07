import { withPluginApi } from "discourse/lib/plugin-api";
import { FILTER_PARAMS } from "../lib/swapmeet.js";

export default {
  name: "swapmeet-discovery",

  initialize() {
    withPluginApi((api) => {
      FILTER_PARAMS.forEach((param) =>
        api.addDiscoveryQueryParam(param, {
          replace: true,
          refreshModel: true,
        })
      );
    });
  },
};
