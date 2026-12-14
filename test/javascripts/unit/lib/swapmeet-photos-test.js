import { setupTest } from "ember-qunit";
import { module, test } from "qunit";
import { buildPhotoStrip } from "discourse/plugins/discourse-swapmeet/discourse/lib/swapmeet-photos";

function cooked(html) {
  const element = document.createElement("div");
  element.innerHTML = html;
  return element;
}

const wrapper = (name) =>
  `<p><div class="lightbox-wrapper"><a class="lightbox" href="/${name}.jpg"><img src="/${name}_690.jpg" alt="${name}"></a></div></p>`;

module("Unit | swapmeet | photos", function (hooks) {
  setupTest(hooks);

  test("moves lightbox photos above the text with a thumbnail per photo", function (assert) {
    const element = cooked(
      `<p>Four drawers.</p>${wrapper("front")}<p>Pickup only.</p>${wrapper("side")}`
    );
    buildPhotoStrip(element);

    const strip = element.firstElementChild;
    assert.true(strip.classList.contains("swapmeet-photos"));
    assert.deepEqual(
      [...strip.querySelectorAll(".swapmeet-photos__photo img")].map((i) => i.alt),
      ["front", "side"]
    );
    assert.dom(".swapmeet-photos__photo.--current img", element).hasAttribute("alt", "front");
    assert.dom(".swapmeet-photos__photo a.lightbox", element).exists({ count: 2 });
    assert.deepEqual(
      [...element.querySelectorAll(".swapmeet-photos__thumb img")].map((i) =>
        i.getAttribute("src")
      ),
      ["/front_690.jpg", "/side_690.jpg"]
    );
    assert.deepEqual(
      [...element.querySelectorAll(":scope > p")].map((p) => p.textContent),
      ["Four drawers.", "Pickup only."],
      "the text stays and the emptied paragraphs go"
    );

    element.querySelectorAll(".swapmeet-photos__thumb")[1].click();
    assert.dom(".swapmeet-photos__photo.--current img", element).hasAttribute("alt", "side");
    assert.dom(".swapmeet-photos__thumb.--current", element).hasAttribute("aria-pressed", "true");
  });

  test("one photo gets no thumbnails", function (assert) {
    const element = cooked(`<p>Lamp.</p>${wrapper("lamp")}`);
    buildPhotoStrip(element);

    assert.dom(".swapmeet-photos__photo.--current", element).exists();
    assert.dom(".swapmeet-photos__thumbs", element).doesNotExist();
  });

  test("leaves quotes, emoji and text-only posts alone and runs once", function (assert) {
    const element = cooked(
      `<p>Hi <img class="emoji" src="/e.png" alt=":wave:"></p><aside class="quote"><blockquote><p><img src="/q.jpg" alt="q"></p></blockquote></aside>`
    );
    const before = element.innerHTML;
    buildPhotoStrip(element);
    assert.strictEqual(element.innerHTML, before);

    const withPhoto = cooked(wrapper("a"));
    buildPhotoStrip(withPhoto);
    buildPhotoStrip(withPhoto);
    assert.dom(".swapmeet-photos", withPhoto).exists({ count: 1 });
  });
});
