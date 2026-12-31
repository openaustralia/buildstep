# frozen_string_literal: true

require "nokogiri"
require "scraperwiki"

page = Nokogiri::HTML("<h1>hello from ruby</h1>")
ScraperWiki.save_sqlite(["name"], { "name" => page.at("h1").text })
