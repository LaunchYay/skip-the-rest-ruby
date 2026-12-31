# frozen_string_literal: true

require "yaml"
require_relative "../skip_the_rest"

module SkipTheRest
  # Adds up what a list of tools costs a month. Dollars and euros stay apart.
  class Bill
    Row = Struct.new(:name, :people, :cost, :error, keyword_init: true)

    attr_reader :rows

    # tools: a hash of names and numbers of people, { "calendly" => 7, "hubspot" => 3 }
    def initialize(tools, client: Client.new)
      @rows = tools.map do |tool, people|
        found = client.cost(tool.to_s, people: people)
        Row.new(name: found.name, people: people, cost: found)
      rescue Error, ArgumentError => e
        Row.new(name: tool.to_s, people: people, error: e.message)
      end
    end

    # The sum of a month for each currency.
    def totals
      priced = rows.filter_map(&:cost).select { |c| c.a_month&.positive? }
      priced.group_by(&:currency).transform_values { |costs| costs.sum(&:a_month) }
    end

    # The rows without a sum: a price on request, by use, or a tool that isn't known.
    def open
      rows.reject { |row| row.cost&.a_month }
    end

    def to_s
      wide = [4, *rows.map { |row| row.name.length }].max
      lines = rows.map do |row|
        line = format("%-#{wide}s  %4s  %s", row.name, row.people, row.error || row.cost.says)
        source = row.cost&.seen&.first
        source ? "#{line}\n#{" " * (wide + 8)}#{source.page}, seen #{source.seen}" : line
      end
      sum = totals.map { |currency, amount| "#{currency} #{format("%.2f", amount)}" }.join(" + ")
      lines << "" << "Together: #{sum.empty? ? "nothing" : sum} a month#{", without #{open.size} that have no sum" if open.any?}"
      lines.join("\n")
    end
  end
end
