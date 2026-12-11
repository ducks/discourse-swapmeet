# frozen_string_literal: true

module Jobs
  class SwapmeetCheckListingFlags < ::Jobs::Base
    def execute(args)
      return if !SiteSetting.swapmeet_enabled

      DiscourseSwapmeet::FlagThreshold.check(Post.find_by(id: args[:post_id]))
    end
  end
end
