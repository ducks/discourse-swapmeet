import { setupTest } from "ember-qunit";
import { module, test } from "qunit";
import {
  formatPrice,
  isListingCategory,
  listingAreas,
} from "discourse/plugins/discourse-swapmeet/discourse/lib/swapmeet";

module("Unit | swapmeet | lib", function (hooks) {
  setupTest(hooks);

  const site = {
    categories: [
      { id: 10 },
      { id: 11, parent_category_id: 10 },
      { id: 12, parent_category_id: 11 },
      { id: 20 },
    ],
  };
  const siteSettings = { swapmeet_categories: "10|30" };

  test("isListingCategory matches configured categories and their children", function (assert) {
    assert.true(isListingCategory(site, siteSettings, 10));
    assert.true(isListingCategory(site, siteSettings, "11"));
    assert.false(isListingCategory(site, siteSettings, 12), "grandchild");
    assert.false(isListingCategory(site, siteSettings, 20));
    assert.false(isListingCategory(site, siteSettings, null));
    assert.false(isListingCategory(site, { swapmeet_categories: "" }, 10));
  });

  test("formatPrice", function (assert) {
    assert.strictEqual(formatPrice(4000, "USD", "en"), "$40");
    assert.strictEqual(formatPrice(4050, "USD", "en"), "$40.50");
    assert.strictEqual(formatPrice(120000, "USD", "en"), "$1,200");
    assert.strictEqual(formatPrice(0, "USD", "en"), "Free");
    assert.strictEqual(formatPrice(null, "USD", "en"), null);
  });

  test("listingAreas trims and drops blanks", function (assert) {
    assert.deepEqual(
      listingAreas({ swapmeet_areas: "Downtown| Eastside |" }),
      ["Downtown", "Eastside"]
    );
    assert.deepEqual(listingAreas({ swapmeet_areas: "" }), []);
  });
});
