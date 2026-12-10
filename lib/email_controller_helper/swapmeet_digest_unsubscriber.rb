# frozen_string_literal: true

module EmailControllerHelper
  class SwapmeetDigestUnsubscriber < BaseEmailUnsubscriber
    def prepare_unsubscribe_options(controller)
      super(controller)
      controller.instance_variable_set(:@swapmeet_digest_unsubscribe, true)
    end

    # One-click unsubscribe arrives as unsubscribe_all, which also turns
    # this digest off.
    def unsubscribe(params)
      updated = super(params)

      if params[:swapmeet_digest_off] || params[:unsubscribe_all]
        SwapmeetDigestPreference.set_enabled!(key_owner, false)
        updated = true
      end

      updated
    end
  end
end
