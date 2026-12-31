# frozen_string_literal: true

require_relative "lib/skip_the_rest/version"

Gem::Specification.new do |spec|
  spec.name = "skip-the-rest"
  spec.version = SkipTheRest::VERSION
  spec.authors = ["Skip The Rest"]
  spec.email = ["directory@skiptherest.com"]
  spec.summary = "What online software costs for your number of people, with the maker's page behind each price."
  spec.description = "Asks the free API of Skip The Rest what a tool such as Calendly or HubSpot costs a team of a given size: " \
                     "the plan it needs, the sum per month and per year, and the page and day where the price was seen. " \
                     "The command software-bill adds up a whole list. No key and no account."
  spec.homepage = "https://skiptherest.com"
  spec.license = "MIT"
  spec.required_ruby_version = ">= 3.0"
  spec.metadata = {
    "homepage_uri" => spec.homepage,
    "source_code_uri" => "https://github.com/LaunchYay/skip-the-rest-ruby",
    "documentation_uri" => "https://github.com/LaunchYay/skip-the-rest-ruby#readme",
    "bug_tracker_uri" => "https://github.com/LaunchYay/skip-the-rest-ruby/issues",
    "rubygems_mfa_required" => "true"
  }
  spec.files = Dir["lib/**/*.rb"] + ["README.md", "LICENSE", "exe/software-bill"]
  spec.bindir = "exe"
  spec.executables = ["software-bill"]
end
