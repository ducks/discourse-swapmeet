# discourse-swapmeet

Local classifieds on Discourse. Configured categories become listing sections
(for sale, wanted, housing, gigs, ...): each topic is a listing with a price,
an area, and a lifecycle (active, sold, expired). Buyers reply to the seller
privately; listings expire and can be renewed.

## Development

Specs and lint run inside a [dv](https://github.com/discourse/dv) agent with
this checkout bind-mounted:

    dv new swapmeet --plugin-local "$PWD"
    make test      # bin/check [spec paths...]
    make lint
    make install-hooks

Releases are date-versioned: `make release VERSION=YYYYMMDD`.
