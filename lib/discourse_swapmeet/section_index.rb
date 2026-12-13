# frozen_string_literal: true

module DiscourseSwapmeet
  # The classifieds front page: each configured category as a directory of
  # sections (its subcategories) and their subsections, with active listing
  # counts. A subsection's listings also count toward its section. A
  # configured category without visible subcategories is its own single
  # section.
  class SectionIndex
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
      @counts =
        SwapmeetListing
          .active
          .joins(:topic)
          .where(topics: { category_id: categories.map(&:id), visible: true, deleted_at: nil })
          .group("topics.category_id")
          .count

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
      {
        id: section.id,
        name: section.name,
        url: section.url,
        count: [section, *subsections].sum { |category| @counts[category.id] || 0 },
        subsections:
          subsections.map do |sub|
            { id: sub.id, name: sub.name, url: sub.url, count: @counts[sub.id] || 0 }
          end,
      }
    end
  end
end
