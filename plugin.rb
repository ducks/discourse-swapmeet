# frozen_string_literal: true

# name: discourse-swapmeet
# about: Local classifieds on Discourse: listings with price, area, and a sold/expired lifecycle.
# version: 20261207
# authors: Jake Goldsborough
# url: https://github.com/ducks/discourse-swapmeet

enabled_site_setting :swapmeet_enabled

register_asset "stylesheets/swapmeet.scss"

module ::DiscourseSwapmeet
  PLUGIN_NAME = "discourse-swapmeet"
end

require_relative "lib/discourse_swapmeet/engine"

after_initialize {}
