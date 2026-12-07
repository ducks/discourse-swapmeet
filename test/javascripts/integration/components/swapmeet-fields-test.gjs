import { fillIn, render, select } from "@ember/test-helpers";
import { module, test } from "qunit";
import { setupRenderingTest } from "discourse/tests/helpers/component-test";
import SwapmeetFields from "discourse/plugins/discourse-swapmeet/discourse/connectors/composer-fields/swapmeet-fields";
import SwapmeetListingBadge from "discourse/plugins/discourse-swapmeet/discourse/connectors/topic-list-after-title/swapmeet-listing-badge";

module("Integration | swapmeet | composer fields", function (hooks) {
  setupRenderingTest(hooks);

  hooks.beforeEach(function () {
    this.siteSettings.swapmeet_categories = "1";
    this.composer = this.owner
      .lookup("service:store")
      .createRecord("composer", { categoryId: 1 });
  });

  test("hidden outside listing categories", async function (assert) {
    this.composer.set("categoryId", 999);
    const outletArgs = { model: this.composer };
    await render(<template><SwapmeetFields @outletArgs={{outletArgs}} /></template>);
    assert.dom(".swapmeet-composer-fields").doesNotExist();
  });

  test("free-text area sets composer fields", async function (assert) {
    const outletArgs = { model: this.composer };
    await render(<template><SwapmeetFields @outletArgs={{outletArgs}} /></template>);

    await fillIn(".swapmeet-composer-price input", "40.50");
    await fillIn(".swapmeet-composer-area input", "Eastside");

    assert.strictEqual(this.composer.swapmeet_price, "40.50");
    assert.strictEqual(this.composer.swapmeet_area, "Eastside");
  });

  test("configured areas render a select", async function (assert) {
    this.siteSettings.swapmeet_areas = "Downtown|Eastside";
    const outletArgs = { model: this.composer };
    await render(<template><SwapmeetFields @outletArgs={{outletArgs}} /></template>);

    await select(".swapmeet-composer-area select", "Downtown");
    assert.strictEqual(this.composer.swapmeet_area, "Downtown");
  });
});

module("Integration | swapmeet | listing badge", function (hooks) {
  setupRenderingTest(hooks);

  test("shows price, area, and non-active status", async function (assert) {
    const outletArgs = {
      topic: {
        swapmeet_listing: {
          price_cents: 25000,
          currency: "USD",
          area: "Eastside",
          status: "sold",
        },
      },
    };
    await render(<template><SwapmeetListingBadge @outletArgs={{outletArgs}} /></template>);

    assert.dom(".swapmeet-price").hasText("$250");
    assert.dom(".swapmeet-area").hasText("Eastside");
    assert.dom(".swapmeet-status").hasText("Sold");
  });

  test("renders nothing for plain topics", async function (assert) {
    const outletArgs = { topic: {} };
    await render(<template><SwapmeetListingBadge @outletArgs={{outletArgs}} /></template>);
    assert.dom(".swapmeet-listing-badge").doesNotExist();
  });
});
