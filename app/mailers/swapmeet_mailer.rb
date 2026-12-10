# frozen_string_literal: true

class SwapmeetMailer < ActionMailer::Base
  include Email::BuildEmailHelper

  def saved_search_digest(user, listing_lines:, count:, unsubscribe_url:)
    saved_searches_url = "#{Discourse.base_url}/u/#{user.encoded_username}/activity/saved-searches"
    build_email(
      user.email,
      template: "swapmeet_mailer.saved_search_digest",
      locale: user.effective_locale,
      count:,
      listings: listing_lines,
      saved_searches_url:,
      # MessageBuilder only adds the unsubscribe footer when url is set.
      url: saved_searches_url,
      include_respond_instructions: false,
      add_unsubscribe_link: true,
      unsubscribe_url:,
    )
  end
end
