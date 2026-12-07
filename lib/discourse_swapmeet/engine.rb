# frozen_string_literal: true

module DiscourseSwapmeet
  class Engine < ::Rails::Engine
    engine_name PLUGIN_NAME
    isolate_namespace DiscourseSwapmeet
  end
end
