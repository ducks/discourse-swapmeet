# frozen_string_literal: true

module DiscourseSwapmeet
  # A custom flag, so admins can rename, disable or delete it from the flags
  # admin page like any other. Created once: the stored id remembers that it
  # was, so a deleted flag stays deleted.
  module ProhibitedFlag
    STORE_KEY = "prohibited_flag_id"
    NAME = "Prohibited item"
    DESCRIPTION = "This listing offers something that isn't allowed to be sold here."

    def self.id
      PluginStore.get(PLUGIN_NAME, STORE_KEY)
    end

    def self.seed!
      return if !id.nil?

      flag =
        Flag.unscoped.custom.find_by(name: NAME) ||
          Flag.create!(
            name: NAME,
            description: DESCRIPTION,
            applies_to: %w[Post],
            notify_type: true,
            auto_action_type: true,
            require_message: false,
            enabled: true,
          )
      PluginStore.set(PLUGIN_NAME, STORE_KEY, flag.id)
    end
  end
end
