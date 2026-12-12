import moment from "moment";
import I18n, { i18n } from "discourse-i18n";

export const LISTING_FIELDS = ["swapmeet_price", "swapmeet_area"];

export const FILTER_PARAMS = [
  "swapmeet_min_price",
  "swapmeet_max_price",
  "swapmeet_area",
  "swapmeet_status",
];

export const PRICE_ORDER = "swapmeet_price";

function configuredIds(siteSettings) {
  return (siteSettings.swapmeet_categories || "")
    .split("|")
    .filter(Boolean)
    .map(Number);
}

// Mirrors DiscourseSwapmeet.listing_category?: a configured category or any
// category below one.
export function isListingCategory(site, siteSettings, categoryId) {
  const configured = configuredIds(siteSettings);
  const parentOf = (id) =>
    site.categories?.find((c) => c.id === id)?.parent_category_id;
  let id = Number(categoryId);

  // Core nests at most three levels deep.
  for (let depth = 0; id && depth < 3; depth++) {
    if (configured.includes(id)) {
      return true;
    }
    id = parentOf(id);
  }
  return false;
}

export function listingAreas(siteSettings) {
  return (siteSettings.swapmeet_areas || "")
    .split("|")
    .map((a) => a.trim())
    .filter(Boolean);
}

export function formatPrice(priceCents, currency, locale = I18n.currentLocale()) {
  if (priceCents === null || priceCents === undefined) {
    return null;
  }
  if (priceCents === 0) {
    return i18n("swapmeet.free");
  }

  return new Intl.NumberFormat(locale.replace("_", "-"), {
    style: "currency",
    currency,
    minimumFractionDigits: priceCents % 100 === 0 ? 0 : 2,
  }).format(priceCents / 100);
}

export function formatDate(date) {
  return date ? moment(date).format("ll") : null;
}

// One line for a saved search: "$100 - $500 · Eastside", "Any price".
export function describeSearch(search, currency, locale) {
  const min = formatPrice(search.min_price_cents, currency, locale);
  const max = formatPrice(search.max_price_cents, currency, locale);
  let price;
  if (min && max) {
    price = i18n("swapmeet.saved_searches.price_range", { min, max });
  } else if (min) {
    price = i18n("swapmeet.saved_searches.price_min", { min });
  } else if (max) {
    price = i18n("swapmeet.saved_searches.price_max", { max });
  } else {
    price = i18n("swapmeet.saved_searches.any_price");
  }
  return search.area ? `${price} · ${search.area}` : price;
}

// "Dec 10" in list rows; the year only once it isn't this year.
export function formatPosted(postedAt) {
  const posted = moment(postedAt);
  return posted.format(
    posted.year() === moment().year() ? "MMM D" : "MMM D, YYYY"
  );
}
