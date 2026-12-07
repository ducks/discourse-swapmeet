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

// Mirrors DiscourseSwapmeet.listing_category?: a configured category or a
// direct subcategory of one.
export function isListingCategory(site, siteSettings, categoryId) {
  const id = Number(categoryId);
  if (!id) {
    return false;
  }

  const configured = configuredIds(siteSettings);
  if (configured.includes(id)) {
    return true;
  }

  const category = site.categories?.find((c) => c.id === id);
  return Boolean(
    category?.parent_category_id &&
      configured.includes(category.parent_category_id)
  );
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

export function formatExpiry(expiresAt) {
  return expiresAt ? moment(expiresAt).format("ll") : null;
}
