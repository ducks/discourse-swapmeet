# frozen_string_literal: true

DiscourseSwapmeet::Engine.routes.draw do
  post "/listings/:topic_id/sold" => "listings#sold", :constraints => { topic_id: /\d+/ }
  post "/listings/:topic_id/renew" => "listings#renew", :constraints => { topic_id: /\d+/ }
end

Discourse::Application.routes.draw { mount ::DiscourseSwapmeet::Engine, at: "/swapmeet" }
