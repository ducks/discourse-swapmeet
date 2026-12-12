# frozen_string_literal: true

module DiscourseSwapmeet
  # Realistic listings for a dev site and screenshots. Listings go through
  # PostCreator, so validation, the listing row and the saved-search job run
  # exactly as for a real post. Safe to run again: existing titles are skipped.
  class DevSeed
    PARENT_NAME = "Classifieds"
    DEFAULT_AREAS = %w[Downtown Eastside Westside Northgate Riverside Southpark].freeze
    SELLERS = %w[
      maple_jo
      rustbucket
      quietfern
      dave_on_7th
      lumen_k
      porchlight
      vintagevic
      odd_jobs_ana
    ].freeze

    # Section => listings, or section => { subsection => listings }. Each
    # listing is [title, price, body]; a nil price is unpriced, "0" is free.
    SECTIONS = {
      "For sale" => {
        "Furniture" => [
          [
            "Mid-century walnut dresser, six drawers",
            "250",
            "Solid walnut, original pulls. Some scratches on top, otherwise great. You haul, it's heavy.",
          ],
          [
            "Standing desk frame, dual motor",
            "180",
            "Frame only, fits tops up to 72 inches. Memory presets work fine. Pickup only.",
          ],
          [
            "Brass floor lamp, works great",
            "40",
            "About five feet tall, three-way switch. New shade last year.",
          ],
          [
            "Queen bed frame with headboard, oak",
            "150",
            "Sturdy, no squeaks. Disassembled and ready to go. Mattress not included.",
          ],
        ],
        "Electronics" => [
          [
            "Sony A6000 with kit lens and two batteries",
            "380",
            "Shutter count around 9k. Comes with charger, strap and a 64GB card. Small scuff on the grip.",
          ],
          [
            "Electric guitar and 15W practice amp",
            "210",
            "Strat copy, plays well, new strings. Amp has a headphone jack. Cable thrown in.",
          ],
        ],
        "Bikes" => [
          [
            "Trek FX 2 hybrid bike, 54cm",
            "320",
            "Ridden maybe twenty times. New tubes, tuned up last month. Lock and lights included.",
          ],
          [
            "Kids balance bike, red",
            "30",
            "Good first bike for ages 2 to 4. Seat adjusts, tires hold air fine.",
          ],
        ],
        "Household" => [
          [
            "Cast iron skillet set (8, 10, 12 inch)",
            "45",
            "Well seasoned, no rust. Moving and can't take them all. Cash or Venmo.",
          ],
          [
            "Vintage Pyrex mixing bowls, set of four",
            "60",
            "Primary colors set, no chips. Some dishwasher fade on the yellow one.",
          ],
          [
            "Weber kettle grill 22 inch",
            "75",
            "Cleaned and ready for summer. Cover and chimney starter included.",
          ],
        ],
        "General" => [
          [
            "Kids snow boots size 2, barely worn",
            "15",
            "Outgrew them before winter even started. Blue, waterproof, warm lining.",
          ],
          [
            "Board game lot, twelve games",
            "55",
            "Catan, Ticket to Ride, Carcassonne and more. All pieces counted.",
          ],
        ],
      },
      "Housing" => [
        [
          "Sunny 1BR near the park, laundry in building",
          "1450",
          "Second floor, south facing, hardwood floors. Cats okay. Available the first of the month.",
        ],
        [
          "Room in quiet 3BR house, shared kitchen",
          "750",
          "Furnished room, utilities included. Two housemates who work days. No smokers please.",
        ],
        [
          "2BR 1BA duplex with yard",
          "1850",
          "Fenced yard, off-street parking for one car. Dogs considered. One year lease.",
        ],
        [
          "Garage space for storage, monthly",
          "120",
          "Dry, lockable single garage. Good for a car or boxes. No workshop use.",
        ],
        [
          "Studio above the bakery, all utilities",
          "1100",
          "Small but bright, smells like bread every morning. Street parking only.",
        ],
        [
          "Summer sublet, 2BR apartment June to August",
          "1600",
          "Fully furnished, bike storage, close to the bus line. Flexible on dates.",
        ],
      ],
      "Jobs" => [
        [
          "Line cook, evenings and weekends",
          nil,
          "Busy neighborhood diner looking for a line cook. Some experience needed. $19/hr plus tips. Stop by after 2pm.",
        ],
        [
          "Part-time bookkeeper for small shop",
          nil,
          "About ten hours a week, flexible schedule. QuickBooks experience a must. Pay depends on experience.",
        ],
        [
          "Dog walker, weekday middays",
          nil,
          "Two friendly labs need a walk around noon, Monday to Friday. Must be reliable. $20 per walk.",
        ],
        [
          "Warehouse help, Saturday shifts",
          nil,
          "Loading and sorting for a local delivery company. Must lift 50 lbs. $18/hr, paid weekly.",
        ],
        [
          "Barista, early mornings",
          nil,
          "Small cafe, 6am to noon shifts. We'll train the right person. Tips are good.",
        ],
      ],
      "Services" => [
        [
          "Handyman, small repairs and assembly",
          nil,
          "Shelves, furniture assembly, leaky faucets, drywall patches. Fair rates, references available.",
        ],
        [
          "Piano lessons for beginners, any age",
          "35",
          "Price is per half hour lesson. Twenty years teaching. Your place or mine.",
        ],
        [
          "Bike repair and tune-ups",
          "50",
          "Basic tune-up price, parts extra. Usually done same week. Pickup available nearby.",
        ],
        [
          "Moving help with a pickup truck",
          nil,
          "Two guys and a truck for small moves and dump runs. Call for a quote.",
        ],
        [
          "Tailoring and alterations",
          nil,
          "Hems, zippers, taking in or letting out. Quick turnaround, reasonable prices.",
        ],
      ],
      "Free stuff" => [
        [
          "Free moving boxes, about thirty",
          "0",
          "Mixed sizes, some wardrobe boxes. On the porch, take what you need.",
        ],
        [
          "Free firewood, already split",
          "0",
          "Half a cord of oak. Bring your own truck and gloves.",
        ],
        [
          "Free upright piano, you move it",
          "0",
          "Old but holds a tune okay. Ground floor, three steps to the street.",
        ],
        [
          "Free garden pots and planters",
          "0",
          "Terracotta and plastic, a couple dozen. Left by the side gate.",
        ],
        [
          "Free couch, clean, no pets",
          "0",
          "Gray three-seater, a little worn on the arms. Has to go by Sunday.",
        ],
      ],
    }.freeze

    # Every Nth listing is closed out, so lists show every status.
    SOLD_EVERY = 6
    EXPIRED_EVERY = 9

    # [section, subsection or nil, listings] for every place listings go.
    def self.leaves
      SECTIONS.flat_map do |section, entries|
        if entries.is_a?(Hash)
          entries.map { |subsection, listings| [section, subsection, listings] }
        else
          [[section, nil, entries]]
        end
      end
    end

    attr_reader :created, :skipped

    def initialize(log: ->(_msg) {})
      @log = log
      @created = 0
      @skipped = 0
    end

    def run!
      parent = ensure_categories!
      ensure_areas!
      sellers = SELLERS.map { |username| ensure_seller!(username) }
      areas = DiscourseSwapmeet.areas

      RateLimiter.disable
      index = 0
      self.class.leaves.each do |section, subsection, listings|
        category = Category.find_by!(name: section, parent_category_id: parent.id)
        if subsection
          category = Category.find_by!(name: subsection, parent_category_id: category.id)
        end
        listings.each do |title, price, body|
          index += 1
          if Topic.exists?(title: title, category_id: category.id)
            @skipped += 1
            next
          end
          create_listing!(
            seller: sellers[index % sellers.size],
            category: category,
            title: title,
            price: price,
            body: body,
            area: areas[index % areas.size],
            index: index,
          )
          @created += 1
        end
      end
      self
    ensure
      RateLimiter.enable
    end

    private

    def ensure_categories!
      parent =
        if SiteSetting.swapmeet_categories_map.any?
          Category.find(SiteSetting.swapmeet_categories_map.first)
        else
          category = find_or_create_category!(PARENT_NAME)
          SiteSetting.swapmeet_categories = category.id.to_s
          @log.call("Set swapmeet_categories to #{PARENT_NAME}")
          category
        end

      if SiteSetting.max_category_nesting < 3
        SiteSetting.max_category_nesting = 3
        @log.call("Set max_category_nesting to 3 for subsections")
      end

      self.class.leaves.each do |section, subsection, _|
        category = find_or_create_category!(section, parent: parent)
        find_or_create_category!(subsection, parent: category) if subsection
      end
      parent
    end

    def find_or_create_category!(name, parent: nil)
      Category.find_by(name: name, parent_category_id: parent&.id) ||
        Category.create!(name: name, parent_category_id: parent&.id, user: Discourse.system_user)
    end

    def ensure_areas!
      return if DiscourseSwapmeet.areas.any?
      SiteSetting.swapmeet_areas = DEFAULT_AREAS.join("|")
      @log.call("Set swapmeet_areas to #{DEFAULT_AREAS.join(", ")}")
    end

    def ensure_seller!(username)
      User.find_by(username: username) ||
        begin
          user =
            User.create!(
              username: username,
              email: "#{username}@example.invalid",
              password: SecureRandom.hex(24),
              active: true,
              approved: true,
            )
          user.change_trust_level!(TrustLevel[2])
          user.activate
          user
        end
    end

    def create_listing!(seller:, category:, title:, price:, body:, area:, index:)
      # Spread over the listing window, newest first, with expired ones
      # placed past it.
      expired = (index % EXPIRED_EVERY).zero?
      age =
        if expired
          (SiteSetting.swapmeet_listing_days + 2).days
        else
          (index * 7).hours
        end
      created_at = Time.zone.now - age

      post =
        PostCreator.create!(
          seller,
          title: title,
          raw: body,
          category: category.id,
          created_at: created_at,
          swapmeet_price: price,
          swapmeet_area: area,
        )
      # The sellers stand in for established users, so drop the "first time
      # posting" banner core adds to their first post.
      PostCustomField.where(post_id: post.id, name: Post::NOTICE).delete_all
      topic = post.topic
      listing = SwapmeetListing.find_by!(topic_id: topic.id)
      listing.update_columns(
        created_at: created_at,
        expires_at: created_at + SiteSetting.swapmeet_listing_days.days,
      )
      topic.update_columns(bumped_at: created_at)

      lifecycle = ListingLifecycle.new(listing.reload, seller)
      if expired
        lifecycle.expire!
      elsif (index % SOLD_EVERY).zero?
        lifecycle.mark_sold!
      end
    end
  end
end
