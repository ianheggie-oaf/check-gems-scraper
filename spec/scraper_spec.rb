# frozen_string_literal: true

require "spec_helper"

RSpec.describe Scraper do
  around do |example|
    Timecop.freeze(Date.new(2026, 12, 13)) do
      VCR.use_cassette("example_com_and_net") { example.run }
    end
  end

  before { ScraperUtils::DbUtils.collect_saves! }
  after { ScraperUtils::DbUtils.save_immediately! }

  it "fetches example.com with Mechanize" do
    details = described_class.fetch_com

    expect(details).to include(url: "https://example.com", title: "Example Domain")
    expect(details[:nodes]).to be_positive
    expect(details[:date_received]).to be_a(Date)
  end

  it "fetches example.net with HTTParty" do
    expect(described_class.fetch_net).to include(url: "https://example.net", title: "Example Domain")
  end

  it "saves a bikeshed record for example.com and a cubby house record for example.net" do
    allow(ScraperWiki).to receive(:select).and_return([])

    described_class.run

    com, net = ScraperUtils::DbUtils.collected_saves
    expect(com).to include("council_reference" => "example-com", "info_url" => "https://example.com",
                           "date_scraped" => "2026-12-13", "on_notice_to" => "2026-12-27")
    expect(com["description"]).to match(/\ABuild \d+ gigantic bikesheds with \d+ nails called Example Domain\z/)
    expect(net).to include("council_reference" => "example-net", "info_url" => "https://example.net")
    expect(net["description"]).to match(/\ABuild \d+ gigantic cubby houses with \d+ nails called Example Domain\z/)
  end
end
