import EmberObject from "@ember/object";
import { click, render } from "@ember/test-helpers";
import { module, test } from "qunit";
import { setupRenderingTest } from "discourse/tests/helpers/component-test";
import SwapmeetGallery from "discourse/plugins/discourse-swapmeet/discourse/components/swapmeet-gallery";

module("Integration | swapmeet | gallery", function (hooks) {
  setupRenderingTest(hooks);

  test("renders a card per listing with image fallback and load more", async function (assert) {
    let loads = 0;
    const list = EmberObject.create({
      canLoadMore: true,
      topics: [
        {
          id: 1,
          url: "/t/lamp/1",
          title: "Brass lamp",
          image_url: "/images/lamp.jpg",
          swapmeet_listing: {
            price_cents: 4000,
            currency: "USD",
            area: "Westside",
            status: "active",
          },
        },
        { id: 2, url: "/t/chat/2", title: "About this category" },
        {
          id: 3,
          url: "/t/couch/3",
          title: "Leather couch",
          swapmeet_listing: { price_cents: 0, currency: "USD", status: "active" },
        },
      ],
      loadMore() {
        loads++;
        return Promise.resolve();
      },
    });

    await render(<template><SwapmeetGallery @list={{list}} /></template>);

    assert.dom(".swapmeet-card").exists({ count: 2 });
    assert
      .dom(".swapmeet-card[data-topic-id='1'] img")
      .hasAttribute("src", "/images/lamp.jpg");
    assert.dom(".swapmeet-card[data-topic-id='1'] .swapmeet-price").hasText("$40");
    assert
      .dom(".swapmeet-card[data-topic-id='2']")
      .doesNotExist("plain topics stay out of the gallery");
    assert
      .dom(".swapmeet-card[data-topic-id='3'] .swapmeet-card__no-image")
      .exists();

    await click(".swapmeet-gallery-load-more");
    assert.strictEqual(loads, 1);
  });

  test("shows an empty state", async function (assert) {
    const list = EmberObject.create({ topics: [] });
    await render(<template><SwapmeetGallery @list={{list}} /></template>);
    assert.dom(".swapmeet-gallery__empty").exists();
  });
});
