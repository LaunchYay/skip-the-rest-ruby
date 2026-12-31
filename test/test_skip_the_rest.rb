# frozen_string_literal: true

require "minitest/autorun"
require "socket"
require "skip_the_rest/bill"

class SkipTheRestTest < Minitest::Test
  CALENDLY = {
    tool: "calendly", name: "Calendly", page: "https://skiptherest.com/tools/calendly?people=7", for: "7 people",
    costs: { says: "$84 a month", a_month: 84, a_year: 1008, currency: "usd", plan: "Standard", how: "7 people at $12 a month.",
             seen_at: [{ page: "https://calendly.com/pricing", words: "$12 /seat/mo", seen: "2026-12-27" }] }
  }.freeze

  # Answers each request in turn and keeps what was asked.
  def serve(*answers)
    server = TCPServer.new("127.0.0.1", 0)
    @asked = []
    thread = Thread.new do
      answers.each do |status, body|
        socket = server.accept
        @asked << socket.gets
        @asked.last << socket.gets until @asked.last.end_with?("\r\n\r\n")
        body = JSON.generate(body) unless body.is_a?(String)
        socket.write "HTTP/1.1 #{status} X\r\nContent-Length: #{body.bytesize}\r\nConnection: close\r\n\r\n#{body}"
        socket.close
      end
    end
    yield SkipTheRest::Client.new(site: "http://127.0.0.1:#{server.addr[1]}", timeout: 5)
  ensure
    thread&.kill
    server&.close
  end

  def test_what_a_tool_costs
    serve([200, CALENDLY]) do |client|
      found = client.cost("calendly & co", people: 7, pay: :year)
      assert_equal ["Calendly", 84, "USD", "Standard", false], [found.name, found.a_month, found.currency, found.plan, found.free?]
      assert_equal ["https://calendly.com/pricing", "2026-12-27"], [found.seen.first.page, found.seen.first.seen]
      assert_match %r{\AGET /api/cost\?tool=calendly\+%26\+co&people=7&pay=year }, @asked.first
      assert_match(/^user-agent: skip-the-rest-ruby/i, @asked.first)
    end
  end

  def test_a_no_comes_with_its_reason
    serve([404, { error: "We don't have nope. submit takes one that is missing." }], [502, "<html>"], [200, "[]"]) do |client|
      assert_equal "We don't have nope.", assert_raises(SkipTheRest::Error) { client.cost("nope") }.message
      assert_match(/502/, assert_raises(SkipTheRest::Error) { client.cost("x") }.message)
      assert_raises(SkipTheRest::Error) { client.cost("x") }
    end
    assert_raises(SkipTheRest::Error) { SkipTheRest::Client.new(site: "http://127.0.0.1:1").cost("x") }
    assert_raises(ArgumentError) { SkipTheRest.cost("x", people: 0) }
    assert_raises(ArgumentError) { SkipTheRest.cost("x", pay: :week) }
  end

  def test_a_bill
    euro = { name: "Moneybird", costs: { says: "€49 a month", a_month: 49, currency: "eur" } }
    free = { name: "Jibble", costs: { says: "free", a_month: 0 } }
    ask = { name: "Big", costs: { says: "the maker gives the price only when asked" } }
    serve([200, CALENDLY], [200, euro], [200, free], [200, ask], [404, { error: "We don't have nope." }]) do |client|
      bill = SkipTheRest::Bill.new({ "calendly" => 7, "moneybird" => 2, "jibble" => 5, "big" => 9, "nope" => 1, "typo" => nil }, client: client)
      assert_equal({ "USD" => 84, "EUR" => 49 }, bill.totals)
      assert_equal %w[Big nope typo], bill.open.map(&:name)
      assert_includes bill.to_s, "https://calendly.com/pricing, seen 2026-12-27"
      assert bill.to_s.end_with?("Together: USD 84.00 + EUR 49.00 a month, 3 without a sum")
    end
  end
end
