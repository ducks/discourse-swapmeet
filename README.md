# discourse-swapmeet

Local classifieds on Discourse. Configured categories become listing sections
(for sale, wanted, housing, gigs, ...): each topic is a listing with a price,
an area, and a lifecycle (active, sold, expired). Buyers reply to the seller
privately; listings expire and can be renewed.

![Section index](docs/screenshots/01-index.png)

![A section as dated one-line rows](docs/screenshots/02-section-list.png)

More in [docs/screenshots](docs/screenshots), regenerated with
`make screenshots`.

## How it works

- **Sections are categories.** Topics in any category listed in
  `swapmeet_categories`, or any category below one, are listings. Set one
  parent ("Classifieds"), put sections under it, and optionally subsections
  under those ("For sale" > "Furniture"). Subsections need core's
  `max_category_nesting` at 3.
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
  area, and a sold/expired badge after the title.
- **Listing page.** Craigslist layout: "Title - $250 (Eastside)" on the
  title line, reply-to-seller and sold/renew buttons above the post, the
  photos moved ahead of the description (one large, thumbnails beneath to
  swap it, lightbox kept), and the small print at the bottom: post id,
  posted, updated after a renewal, expires.
- **Front page.** `/swapmeet` (linked as "Classifieds" in the sidebar) is
  a directory per configured category: a rail with "Post a listing", a
  search box scoped to the category, and the areas linked to the
  category's listings filtered by area, beside columns of sections with
  their subsections and active listing counts. A subsection's listings
  count toward its section. A configured category with no subcategories
  is shown as a single section. Admins can make it the site's homepage by
  picking "Classifieds" in core's `default_homepage` setting (offered once
  `swapmeet_categories` is set); crawlers keep the regular homepage, since
  the page renders client-side.
- **Rows.** In listing categories the topic list drops the posters,
  replies, views and activity columns and adds the posting date (the
  renewal date once renewed), so each listing is one line: date, title,
  price, area. Core's list stays underneath, so bulk select, unread state
  and paging still work. Titles use the theme's link color, and a purple
  mixed from its colors once read, so they follow light and dark schemes.
- **Lifecycle.** The seller (or a moderator) can mark a listing sold, which
  closes the topic. Renew extends `expires_at` and bumps the topic; an active
  listing can be renewed once `swapmeet_renew_after_days` have passed, while
  sold and expired listings can always be relisted (reopening the topic).
  An hourly job expires listings past `expires_at` and closes their topics.
  Topics a moderator closed are never reopened by a renew.
- **Limits.** `swapmeet_max_active_listings` caps active listings per user
  on creation and relist; staff are exempt.
- **Browsing.** Listing categories get a filter bar: price range, area,
  status (active by default; sold, expired, all) and sort (newest, price low
  to high, high to low). Filters are topic list params
  (`swapmeet_min_price`, `swapmeet_max_price`, `swapmeet_area`,
  `swapmeet_status`, `order=swapmeet_price`) so URLs are shareable and the
  JSON lists accept them too. Area matches exactly when areas are configured,
  substring otherwise. Unpriced listings sort last and drop out of price
  filters. Lists outside listing categories keep sold/expired listings.
  Listing categories leave out their pinned "About" topics, so a section
  lists nothing but listings.
- **Gallery.** A list/gallery toggle in the filter bar swaps the topic list
  for a card grid (first image, price, status, title, area) with a load-more
  button. The choice is remembered per browser and only applies to listing
  categories.
- **Phones.** Listing rows lead with the posting date in place of the
  avatar and drop the reply count and activity; the filter bar folds behind
  a "Filters" button (open when a filter is in use); the directory's areas
  wrap into a line. `mobile-*` screenshots show each page at 390px.
- **Contacting the seller.** Active, open listings show a "Reply to seller"
  button that opens a private message to the seller, titled after the
  listing and linking back to it. It follows core PM rules (who may send
  PMs, the seller's PM preference, suspensions) and is hidden from the
  seller. Logged-out visitors get the button as a login prompt.
- **Public replies.** On by default. With `swapmeet_public_replies` off,
  only staff can reply in a listing topic, so "Reply to seller" is the way
  to reach the seller. Core's reply buttons hide because the topic reports
  `can_create_post: false`; the seller can still edit the listing, and
  existing replies stay visible.
  `swapmeet_private_reply_categories` does the same for chosen categories
  and everything below them, say Jobs, while the rest stay open. The dev
  seed sets it to Jobs.
- **Seller listings.** Profiles get a "Listings" activity tab: the user's
  listings in every status, built on core's created-by list with
  `swapmeet_listings_only=true`. The seller (or a moderator) gets mark sold,
  renew and relist inline. Core's profile visibility rules apply, including
  `hide_new_user_profiles`.
- **Saved searches.** "Save search" in the filter bar stores the applied
  price range and area for that category (`swapmeet_saved_searches`, capped
  by `swapmeet_max_saved_searches`). When a listing is created, a job finds
  matching searches with the filter bar's rules (a parent category's search
  covers its sections and subsections; unpriced listings only match searches
  without a price range) and sends each user one core `custom` notification.
  Users who muted or ignored the seller, or can't see the topic, are
  skipped. Searches are listed and deleted on a private "Saved searches"
  activity tab.
- **Digest email.** A daily job emails each user the matches they haven't
  read on the site since their last digest (within the last day), for
  listings still active, built on core's email templating. It honours the
  user's email level, has a one-click unsubscribe link (its own unsubscribe
  type, so it can be turned off alone), and can be toggled on the Saved
  searches tab. `swapmeet_saved_search_digest` turns it off site-wide.
- **Moderation.** A "Prohibited item" custom flag is created once on
  migrate (admins can rename, disable or delete it under Admin > Flags; a
  deleted one is not recreated). The flag modal only offers it on listing
  topics. It counts toward core's auto-hide like spam. On top of core's
  score-based hiding, a listing is hidden once `swapmeet_flags_to_hide`
  different users have pending flags on it: core unlists the topic and
  messages the seller, and a moderator disagreeing restores it. Hidden
  listings stop offering "Reply to seller". Staff listings are left to
  moderators.
- **Serialization.** Topic view and topic list items carry a
  `swapmeet_listing` object with `can_mark_sold`, `can_renew` and
  `renewable_at` for the viewer; the list preloads it in one query. The topic
  view also adds `can_contact_seller`.
- **Endpoints.** `POST /swapmeet/listings/:topic_id/sold` and `.../renew`
  return the updated listing, or 422 with the reason a transition is refused.
  `GET /swapmeet/sections.json` returns the front page data.
  `GET`/`POST /swapmeet/saved_searches` and `DELETE /swapmeet/saved_searches/:id`
  manage the current user's saved searches; `PUT /swapmeet/saved_searches/digest`
  toggles their digest email.

## Settings

| Setting | Default | |
|---|---|---|
| `swapmeet_categories` | none | listing categories (subcategories included) |
| `swapmeet_areas` | none | allowed areas; empty = free text |
| `swapmeet_currency` | `USD` | ISO 4217 code stamped on new listings |
| `swapmeet_listing_days` | 30 | days until a listing expires |
| `swapmeet_renew_after_days` | 3 | days before an active listing can be renewed again |
| `swapmeet_max_active_listings` | 0 | active listings per user; 0 = unlimited |
| `swapmeet_max_saved_searches` | 20 | saved searches per user |
| `swapmeet_saved_search_digest` | true | daily email of unseen saved search matches |
| `swapmeet_flags_to_hide` | 3 | distinct flaggers that hide a listing; 0 = core only |
| `swapmeet_public_replies` | true | anyone can reply in listing topics; off = staff only |
| `swapmeet_private_reply_categories` | none | categories (and below) where only staff reply |

## Development

Specs and lint run inside a [dv](https://github.com/discourse/dv) agent with
this checkout bind-mounted:

    dv new swapmeet --plugin-local "$PWD"
    make test      # rspec incl. system specs: bin/check [spec paths...]
    make qunit
    make lint      # core's rubocop/stree/eslint/prettier on plugin files
    make screenshots  # seed data rendered into docs/screenshots
    make install-hooks

For a dev site with something to look at, seed about thirty listings across
For sale, Housing, Jobs, Services and Free stuff, with a mix of prices,
areas, ages and statuses:

    dv run --name swapmeet -- bash -lc 'cd /var/www/discourse && LOAD_PLUGINS=1 bin/rake swapmeet:seed'

It posts through the normal composer path as a handful of TL2 sellers, with
public-domain photos from `db/seed_images` (sources in its `CREDITS.md`) on
most listings so the gallery has something to show. If
`swapmeet_categories` is empty it creates a "Classifieds" parent and points
the setting at it; otherwise the sections go under the first configured
category. "For sale" gets subsections, so it sets `max_category_nesting` to
three. Empty `swapmeet_areas` gets a default set. Running it again skips
listings that already exist. It refuses to run in production without
`FORCE=1`.

Releases are date-versioned: `make release VERSION=YYYYMMDD`.
