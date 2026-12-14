import { i18n } from "discourse-i18n";

// Top-level images only: quotes, oneboxes and image grids keep their own
// layout. Core cooks an image as <p><div class="lightbox-wrapper">, which the
// parser splits into an empty <p> and a bare wrapper.
const PHOTO_SELECTOR = [
  ":scope > .lightbox-wrapper",
  ":scope > p > .lightbox-wrapper",
  ":scope > p > img:not(.emoji)",
].join(", ");

function show(strip, index) {
  strip.querySelectorAll(".swapmeet-photos__photo").forEach((photo, i) => {
    photo.classList.toggle("--current", i === index);
  });
  strip.querySelectorAll(".swapmeet-photos__thumb").forEach((thumb, i) => {
    thumb.classList.toggle("--current", i === index);
    thumb.setAttribute("aria-pressed", i === index ? "true" : "false");
  });
}

function isBlank(node) {
  return (
    node.tagName === "P" &&
    node.textContent.trim() === "" &&
    !node.querySelector("img, a, video, iframe")
  );
}

// Moves a listing's photos above the description: one large photo with a
// row of thumbnails that swap it. Lightbox links stay on the photos.
export function buildPhotoStrip(cooked) {
  if (cooked.querySelector(":scope > .swapmeet-photos")) {
    return;
  }

  const photos = [...cooked.querySelectorAll(PHOTO_SELECTOR)];
  if (photos.length === 0) {
    return;
  }

  const strip = document.createElement("div");
  strip.className = "swapmeet-photos";
  const main = document.createElement("div");
  main.className = "swapmeet-photos__main";
  strip.append(main);

  const parents = new Set();
  photos.forEach((photo) => {
    if (photo.parentElement !== cooked) {
      parents.add(photo.parentElement);
    }
    const frame = document.createElement("div");
    frame.className = "swapmeet-photos__photo";
    frame.append(photo);
    main.append(frame);
  });

  if (photos.length > 1) {
    const thumbs = document.createElement("div");
    thumbs.className = "swapmeet-photos__thumbs";
    photos.forEach((photo, index) => {
      const img = photo.tagName === "IMG" ? photo : photo.querySelector("img");
      const thumb = document.createElement("button");
      thumb.type = "button";
      thumb.className = "swapmeet-photos__thumb";
      thumb.setAttribute(
        "aria-label",
        i18n("swapmeet.photo", { number: index + 1, count: photos.length })
      );
      if (img) {
        const small = document.createElement("img");
        small.src = img.getAttribute("src");
        small.alt = "";
        small.loading = "lazy";
        thumb.append(small);
      }
      thumb.addEventListener("click", () => show(strip, index));
      thumbs.append(thumb);
    });
    strip.append(thumbs);
  }

  parents.forEach((p) => isBlank(p) && p.remove());
  [...cooked.children].forEach((child) => isBlank(child) && child.remove());

  cooked.prepend(strip);
  show(strip, 0);
}
