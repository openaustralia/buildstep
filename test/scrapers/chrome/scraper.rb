# frozen_string_literal: true

require "scraperwiki"
require "selenium-webdriver"

options = Selenium::WebDriver::Options.chrome(args: ["--headless=new", "--no-sandbox"])
driver = Selenium::WebDriver.for(:chrome, options: options)
begin
  driver.get("file://#{File.expand_path('page.html')}")
  ScraperWiki.save_sqlite(["name"], { "name" => driver.find_element(tag_name: "h1").text })
ensure
  driver.quit
end
