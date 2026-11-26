# frozen_string_literal: true

require "minitest/autorun"
require "tmpdir"
require_relative "../lib/lead_list_dedupe"

class TestDedupe < Minitest::Test
  L = LeadListDedupe

  def test_norm_email
    assert_equal "jane@example.com", L.norm_email("  Jane@Example.COM ")
    assert_equal "jane@example.com", L.norm_email("mailto:jane@example.com")
    assert_equal "", L.norm_email("not an email")
  end

  def test_norm_linkedin
    want = "https://www.linkedin.com/in/jane-doe-123"
    assert_equal want, L.norm_linkedin("http://linkedin.com/in/Jane-Doe-123/?utm_source=x")
    assert_equal want, L.norm_linkedin("https://uk.linkedin.com/in/jane-doe-123/")
    assert_equal want, L.norm_linkedin("www.linkedin.com/in/jane-doe-123")
    assert_equal "https://www.linkedin.com/company/acme", L.norm_linkedin("https://www.linkedin.com/company/Acme/about")
    assert_equal "", L.norm_linkedin("https://example.com/in/jane")
  end

  def test_norm_domain
    assert_equal "example.com", L.norm_domain("https://www.Example.com/about?x=1")
    assert_equal "example.com", L.norm_domain("example.com:443/")
  end

  def table(csv)
    CSV.parse(csv, headers: true)
  end

  def test_dedupe_by_email_linkedin_and_name_domain
    t = table(<<~CSV)
      First Name,Last Name,Email,LinkedIn,Website,Title
      Jane,Doe,Jane@Example.com,,https://www.example.com,
      Jane,Doe,jane@example.com,,example.com,VP Sales
      Sam,Roe,,https://www.linkedin.com/in/sam-roe/?x=1,acme.io,CEO
      Samuel,Roe,sam@acme.io,http://linkedin.com/in/SAM-ROE,acme.io,
      Pat,Lee,,,acme.io,
      pat,lee,,,https://acme.io/team,COO
      Kim,Wu,kim@wu.com,,wu.com,
    CSV
    kept, dupes, report = L.run(t)
    assert_equal 4, kept.size
    assert_equal 3, dupes.size
    assert_equal({ input: 7, kept: 4, duplicates: 3 }, report.slice(:input, :kept, :duplicates))
    jane = kept.first
    assert_equal "VP Sales", jane["Title"], "blank fields are filled from the duplicate"
    sam = kept[1]
    assert_equal "sam@acme.io", sam["Email"], "email filled from the later duplicate"
    assert_equal 2, dupes.first["duplicate_of_row"]
    assert_equal [2, 4, 6], dupes.map { |d| d["duplicate_of_row"] }, "points at the kept row in the input file"
  end

  def test_csv_roundtrip
    Dir.mktmpdir do |d|
      src = File.join(d, "in.csv")
      File.write(src, "email,name\na@x.com,A\nA@X.com,A\n")
      out = `ruby #{File.expand_path('../bin/lead-list-dedupe', __dir__)} #{src} --out #{d}/o.csv --dupes #{d}/d.csv`
      assert_match(/input 2  kept 1  duplicates 1/, out)
      assert_equal 2, CSV.read("#{d}/o.csv").size
      assert_equal %w[email name duplicate_of_row input_row], CSV.read("#{d}/d.csv").first
    end
  end
end
