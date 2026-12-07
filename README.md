# discourse-swapmeet

Local classifieds on Discourse. Configured categories become listing sections
(for sale, wanted, housing, gigs, ...): each topic is a listing with a price,
an area, and a lifecycle (active, sold, expired). Buyers reply to the seller
privately; listings expire and can be renewed.

## How it works

- **Sections are categories.** Topics in any category listed in
  `swapmeet_categories`, or a direct subcategory of one, are listings. Set one
  parent ("Swapmeet") and put sections under it.
- **One row per listing.** `swapmeet_listings` holds typed columns keyed by
  `topic_id` (cascading delete): `price_cents` (nil = not stated, 0 = free),
  `currency`, `area`, `status` (`active`/`sold`/`expired`, check-constrained),
  `expires_at`, `closed_at`. No topic custom fields.
- **Authoring.** The composer sends `swapmeet_price` and `swapmeet_area`.
  Creation validates them in `after_validate_topic` and writes the row on
  `topic_created`. Edits go through `PostRevisor.track_topic_field`, so price
  and area changes appear in the post's revision history.
- **Areas.** `swapmeet_areas` is an optional fixed list. When set, new
  listings must pick one; when empty, area is free text.
- **UI.** Price and area fields appear in the composer for listing
  categories (a select when areas are configured). Topic lists show price,
  area, and a sold/expired badge after the title; the topic page shows a
  listing header with the expiry date.
- **Serialization.** Topic view and topic list items carry a
  `swapmeet_listing` object; the list preloads it in one query.

## Settings

| Setting | Default | |
|---|---|---|
| `swapmeet_categories` | none | listing categories (subcategories included) |
| `swapmeet_areas` | none | allowed areas; empty = free text |
| `swapmeet_currency` | `USD` | ISO 4217 code stamped on new listings |
| `swapmeet_listing_days` | 30 | days until a listing expires |

## Development

Specs and lint run inside a [dv](https://github.com/discourse/dv) agent with
this checkout bind-mounted:

    dv new swapmeet --plugin-local "$PWD"
    make test      # rspec incl. system specs: bin/check [spec paths...]
    make qunit
    make lint      # core's rubocop/stree/eslint/prettier on plugin files
    make install-hooks

Releases are date-versioned: `make release VERSION=YYYYMMDD`.
