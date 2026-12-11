# frozen_string_literal: true

desc "Seed realistic swapmeet listings for development and screenshots"
task "swapmeet:seed" => :environment do
  if Rails.env.production? && ENV["FORCE"] != "1"
    abort "Refusing to seed listings in production. Set FORCE=1 to override."
  end

  require_relative "../discourse_swapmeet/dev_seed"

  seed = DiscourseSwapmeet::DevSeed.new(log: ->(msg) { puts msg }).run!
  puts "Created #{seed.created} listings, skipped #{seed.skipped} that already exist."
end
