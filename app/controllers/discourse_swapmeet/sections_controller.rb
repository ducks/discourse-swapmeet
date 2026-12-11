# frozen_string_literal: true

module DiscourseSwapmeet
  class SectionsController < ::ApplicationController
    requires_plugin PLUGIN_NAME
    skip_before_action :check_xhr, only: :show

    # The Ember app renders the page; a direct visit just needs the shell.
    def show
      render "default/empty"
    end

    def index
      render json: SectionIndex.new(guardian)
    end
  end
end
