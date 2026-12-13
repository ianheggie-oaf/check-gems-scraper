#!/usr/bin/env ruby
# frozen_string_literal: true

# Dummy scraper: if this runs and saves a record, the full set of gems commonly used by scrapers
# installed, loaded and worked (everything except a web browser).

Bundler.require

require "scraperwiki"
require "mechanize"
require "httparty"
require "scraper_utils"
require "time"

# Fetches example.com (with Mechanize) and example.net (with HTTParty), saving a sample record for each
class Scraper
  URL = "https://example.com"
  OTHER_URL = "https://example.net" # same content, fetched the way httparty scrapers do it

  # example.com via Mechanize
  def self.fetch_com
    page = Mechanize.new.get(URL)
    page_details(URL, page.body, page.response["last-modified"])
  end

  # example.net via HTTParty, inside the scraper_utils throttle
  def self.fetch_net
    response = ScraperUtils::MiscUtils.throttle_block { HTTParty.get(OTHER_URL) }
    raise "Unexpected response #{response.code} from #{OTHER_URL}" unless response.code == 200

    page_details(OTHER_URL, response.body, response.headers["last-modified"])
  end

  def self.page_details(url, body, last_modified)
    doc = Nokogiri::HTML(body)
    { url: url, nodes: doc.search("*").size, size: body.size, title: doc.at("title").text.strip,
      date_received: last_modified ? Time.httpdate(last_modified).to_date : Date.today, }
  end

  # Required fields, plus every optional one so a full record is exercised
  def self.record_for(details, reference:, building:, address:)
    {
      "council_reference" => reference,
      "address" => address,
      "description" => "Build #{details[:nodes]} gigantic #{building} with #{details[:size]} nails " \
                       "called #{details[:title]}",
      "info_url" => details[:url],
      "date_scraped" => Date.today.to_s,
      "date_received" => details[:date_received].to_s,
      "on_notice_from" => Date.today.to_s,
      "on_notice_to" => (Date.today + 14).to_s,
      "comment_email" => "nobody@example.com",
      "comment_authority" => "Example Council",
    }
  end

  def self.run
    [
      record_for(fetch_com, reference: "example-com", building: "bikesheds",
                            address: "123 Fictional Street SAMPLEVILLE NSW 9999"),
      record_for(fetch_net, reference: "example-net", building: "cubby houses",
                            address: "125 Fictional Street SAMPLEVILLE NSW 9999"),
    ].each { |record| ScraperUtils::DbUtils.save_record(record) }

    ScraperWiki.select("* FROM data").each { |row| puts row }
  end
end

# Run the scraper whilst allowing this file to be required in tests without auto-execution
Scraper.run if __FILE__ == $PROGRAM_NAME
