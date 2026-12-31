# skip-the-rest

What online software costs for your number of people, with the maker's own page behind each price.

```sh
$ gem install skip-the-rest
$ software-bill calendly 7 clockify 10
Calendly     7  $84 a month, or $840 for a year at once
             https://calendly.com/pricing, seen 2026-12-27
Clockify    10  $49.90 a month, or $478.80 for a year at once
             https://clockify.me/help/administration/subscription-plans, seen 2026-12-24

Together: USD 133.90 a month
```

A longer list goes in a file with lines such as `calendly: 7`: `software-bill tools.yml`. It ends with 1 when a tool has no sum.

## In your code

```ruby
require "skip_the_rest"

calendly = SkipTheRest.cost("calendly", people: 7)
calendly.says       # => "$84 a month, or $840 for a year at once"
calendly.a_month    # => 84
calendly.plan       # => "Standard"
calendly.seen.first # => the maker's page, the day it was seen, and the words on it
```

`pay: :year` takes whatever costs least over a year. `SkipTheRest::Bill.new({ "calendly" => 7, "hubspot" => 3 })` gives the rows, the sum per currency and what has no sum.

## Good to know

- It covers the software that small teams use, such as booking, CRM, help desks, invoicing and time tracking. A tool that isn't there raises `SkipTheRest::Error`, which says so.
- `a_month` is `nil` when a maker names no price. `says` tells you why.
- A price is in the currency its maker asks for. Nothing is converted.
- Prices change. `seen` is the day a price was last seen on its maker's page, so show that day with it.
- The API is free, needs no key and takes 120 requests a minute: [skiptherest.com/api](https://skiptherest.com/api). What is sent: the name of the tool, the number of people and the version of this gem. The [privacy page](https://skiptherest.com/privacy) says what is kept.

Made by [Skip The Rest](https://skiptherest.com), with the help of an AI agent. MIT license.
