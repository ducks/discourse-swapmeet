# frozen_string_literal: true

module DiscourseSwapmeet
  # The classifieds front page: each configured category as a group of
  # sections (its subcategories), with active listing counts and the newest
  # few listings per section. A section's own subcategories are listed as
  # subsections and roll up into its count and newest listings. A configured
  # category without visible subcategories is its own single section.
  class SectionIndex
    LATEST = 5

    def initialize(guardian)
      @guardian = guardian
    end

    def as_json(*)
      configured = SiteSetting.swapmeet_categories_map
      visible = Category.secured(@guardian)
      categories = visible.where(id: configured).to_a
      # Core nests at most three levels, so two hops reach every descendant.
      2.times { categories |= visible.where(parent_category_id: categories.map(&:id)).to_a }
      @children = categories.group_by(&:parent_category_id)
      @counts = active_listings(categories.map(&:id)).group("topics.category_id").count

      groups =
        configured.filter_map do |id|
          parent = categories.find { |category| category.id == id }
          next if parent.nil?

          sections = children_of(parent)
          sections = [parent] if sections.empty?
          {
            id: parent.id,
            name: parent.name,
            url: parent.url,
            sections: sections.map { |section| section_json(section, parent) },
          }
        end

      { groups: groups }
    end

    private

    def children_of(category)
      (@children[category.id] || []).sort_by { |child| [child.position || 0, child.id] }
    end

    def section_json(section, parent)
      subsections = section == parent ? [] : children_of(section)
      ids = [section.id, *subsections.map(&:id)]
      latest =
        active_listings(ids)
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
        count: ids.sum { |id| @counts[id] || 0 },
        subsections:
          subsections.map do |sub|
            { id: sub.id, name: sub.name, url: sub.url, count: @counts[sub.id] || 0 }
          end,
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
