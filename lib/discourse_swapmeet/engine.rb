# frozen_string_literal: true

module DiscourseSwapmeet
  class Engine < ::Rails::Engine
    engine_name PLUGIN_NAME
    isolate_namespace DiscourseSwapmeet
    # The plugin loader already registers lib/tasks; the engine would load
    # them a second time and every task would run twice.
    paths["lib/tasks"] = []
  end
end
