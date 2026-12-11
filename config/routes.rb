# frozen_string_literal: true

DiscourseSwapmeet::Engine.routes.draw do
  get "/" => "sections#show"
  get "/sections" => "sections#index"

  post "/listings/:topic_id/sold" => "listings#sold", :constraints => { topic_id: /\d+/ }
  post "/listings/:topic_id/renew" => "listings#renew", :constraints => { topic_id: /\d+/ }

  get "/saved_searches" => "saved_searches#index"
  post "/saved_searches" => "saved_searches#create"
  put "/saved_searches/digest" => "saved_searches#digest"
  delete "/saved_searches/:id" => "saved_searches#destroy", :constraints => { id: /\d+/ }
end

Discourse::Application.routes.draw { mount ::DiscourseSwapmeet::Engine, at: "/swapmeet" }
