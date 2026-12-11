# frozen_string_literal: true

module DiscourseSwapmeet
  # The classifieds front page: each configured category as a group of
  # sections (its subcategories), with active listing counts and the newest
  # few listings per section. A configured category without visible
  # subcategories is its own single section.
  class SectionIndex
    LATEST = 5

    def initialize(guardian)
      @guardian = guardian
    end

    def as_json(*)
      configured = SiteSetting.swapmeet_categories_map
      visible = Category.secured(@guardian)
      categories =
        visible.where(id: configured).or(visible.where(parent_category_id: configured)).to_a
      @counts = active_listings(categories.map(&:id)).group("topics.category_id").count

      groups =
        configured.filter_map do |id|
          parent = categories.find { |category| category.id == id }
          next if parent.nil?

          sections =
            categories
              .select { |category| category.parent_category_id == parent.id }
              .sort_by { |category| [category.position || 0, category.id] }
          sections = [parent] if sections.empty?
          {
            id: parent.id,
            name: parent.name,
            url: parent.url,
            sections: sections.map { |section| section_json(section) },
          }
        end

      { groups: groups }
    end

    private

    def section_json(section)
      latest =
        active_listings([section.id])
          .includes(:topic)
          .order("topics.bumped_at DESC")
          .limit(LATEST)
          .map do |listing|
            {
              topic_id: listing.topic_id,
              title: listing.topic.title,
              url: listing.topic.relative_url,
              listing: SwapmeetListingSerializer.new(listing, root: false).as_json,
            }
          end

      {
        id: section.id,
        name: section.name,
        url: section.url,
        color: section.color,
        count: @counts[section.id] || 0,
        latest: latest,
      }
    end

    def active_listings(category_ids)
      SwapmeetListing
        .active
        .joins(:topic)
        .where(topics: { category_id: category_ids, visible: true, deleted_at: nil })
    end
  end
end
