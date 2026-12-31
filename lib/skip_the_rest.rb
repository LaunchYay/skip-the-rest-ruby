# frozen_string_literal: true

require "json"
require "net/http"
require "uri"
require_relative "skip_the_rest/version"

# What online software costs a team, from the free API of https://skiptherest.com.
#
#   answer = SkipTheRest.cost("calendly", people: 7)
#   answer.says        # => "$84 a month, or $840 for a year at once"
#   answer.seen.first  # => the maker's page, and the day the price was seen there
module SkipTheRest
  # A page of the maker, the day it was last seen, and the words on it that hold the price.
  Source = Struct.new(:page, :seen, :words, keyword_init: true)

  # What one tool costs. a_month and a_year are nil when the maker names no price; says tells why.
  Cost = Struct.new(:tool, :name, :people, :says, :a_month, :a_year, :currency, :plan, :how, :seen, :page,
                    keyword_init: true) do
    def free?
      a_month&.zero? || false
    end
  end

  # The API said no, or gave no answer. The message says what to change.
  class Error < StandardError; end

  class << self
    # tool: its name, or the address of its site. pay: :month, or :year for what costs least over a year.
    def cost(tool, people: 1, pay: :month)
      Client.new.cost(tool, people: people, pay: pay)
    end
  end

  # One place to change the address or the time it may take.
  class Client
    AGENT = "skip-the-rest-ruby/#{VERSION}"

    def initialize(site: "https://skiptherest.com", timeout: 10)
      @site = site
      @timeout = timeout
    end

    # See SkipTheRest.cost.
    def cost(tool, people: 1, pay: :month)
      raise ArgumentError, "people has to be a whole number from 1" unless people.is_a?(Integer) && people.positive?
      raise ArgumentError, "pay is :month or :year" unless %i[month year].include?(pay)

      asked = { tool: tool, people: people }
      asked[:pay] = "year" if pay == :year
      data = get("/api/cost", asked)
      price = data["costs"] || {}
      Cost.new(
        tool: data["tool"], name: data["name"], people: people, says: price["says"],
        a_month: price["a_month"], a_year: price["a_year"], currency: price["currency"]&.upcase,
        plan: price["plan"], how: price["how"], page: data["page"],
        seen: (price["seen_at"] || []).map { |s| Source.new(page: s["page"], seen: s["seen"], words: s["words"]) }
      )
    end

    private

    def get(path, asked)
      uri = URI("#{@site}#{path}")
      uri.query = URI.encode_www_form(asked)
      answer = Net::HTTP.start(uri.host, uri.port, use_ssl: uri.scheme == "https",
                                                   open_timeout: @timeout, read_timeout: @timeout) do |http|
        http.get(uri.request_uri, "User-Agent" => AGENT, "Accept" => "application/json")
      end
      data = JSON.parse(answer.body.to_s)
      raise Error, "an answer in another shape than expected" unless data.is_a?(Hash)
      raise Error, reason(data["error"]) if data["error"]
      raise Error, "the API answered #{answer.code}" unless answer.is_a?(Net::HTTPSuccess)

      data
    rescue JSON::ParserError
      raise Error, "the API answered #{answer.code} without words"
    rescue SystemCallError, SocketError, IOError, Timeout::Error, OpenSSL::SSL::SSLError => e
      raise Error, "no connection: #{e.message}"
    end

    # The API ends a no with a hint for assistants, about a tool of theirs called submit.
    def reason(text)
      text.to_s.sub(/ submit takes one.*/m, "")
    end
  end
end
