# frozen_string_literal: true

require "csv"
require "uri"

# Normalise and de-duplicate a CSV lead list. Standard library only.
module LeadListDedupe
  VERSION = "0.1.0"

  EMAIL_COLS    = %w[email work_email email_address].freeze
  LINKEDIN_COLS = %w[linkedin linkedin_url linkedin_profile profile_url person_linkedin_url].freeze
  DOMAIN_COLS   = %w[domain company_domain website company_website].freeze
  FIRST_COLS    = %w[first_name firstname].freeze
  LAST_COLS     = %w[last_name lastname].freeze
  NAME_COLS     = %w[name full_name].freeze

  module_function

  def find_col(headers, candidates)
    headers.find { |h| candidates.include?(h.to_s.strip.downcase.tr(" ", "_")) }
  end

  def clean_text(v)
    v.to_s.gsub(/[[:space:]]+/, " ").strip
  end

  def norm_email(v)
    e = clean_text(v).downcase.sub(/\Amailto:/, "")
    e.match?(/\A[^@\s]+@[^@\s]+\.[^@\s.]+\z/) ? e : ""
  end

  # https://www.linkedin.com/in/jane-doe-123/?utm=x  ->  https://www.linkedin.com/in/jane-doe-123
  def norm_linkedin(v)
    s = clean_text(v)
    return "" if s.empty?
    s = "https://#{s}" unless s.match?(%r{\Ahttps?://}i)
    uri = URI.parse(s) rescue (return "")
    return "" unless uri.host.to_s.downcase.end_with?("linkedin.com")
    m = uri.path.to_s.match(%r{\A/(in|company)/([^/]+)}i)
    return "" unless m
    "https://www.linkedin.com/#{m[1].downcase}/#{URI.decode_www_form_component(m[2]).downcase}"
  end

  def norm_domain(v)
    s = clean_text(v).downcase
    return "" if s.empty?
    s = s.sub(%r{\A[a-z][a-z0-9+.-]*://}, "").sub(/\Awww\./, "")
    s.split(%r{[/?#]}).first.to_s.sub(/:\d+\z/, "")
  end

  def field(row, col)
    col ? row[col] : nil
  end

  # Returns [clean_rows, duplicate_rows, report]
  def run(table)
    headers = table.headers
    ec = find_col(headers, EMAIL_COLS)
    lc = find_col(headers, LINKEDIN_COLS)
    dc = find_col(headers, DOMAIN_COLS)
    fc = find_col(headers, FIRST_COLS)
    xc = find_col(headers, LAST_COLS)
    nc = find_col(headers, NAME_COLS)

    index = {}
    kept = []
    kept_input_row = []
    dupes = []
    table.each_with_index do |orig, i|
      row = orig.to_h.transform_values { |v| clean_text(v) }
      row[ec] = norm_email(row[ec]) if ec
      row[lc] = norm_linkedin(row[lc]) if lc
      row[dc] = norm_domain(row[dc]) if dc
      name = clean_text(nc ? row[nc] : [fc && row[fc], xc && row[xc]].compact.join(" ")).downcase
      domain = dc ? row[dc] : (ec && row[ec].to_s.include?("@") ? row[ec].split("@").last : "")
      keys = []
      keys << "email:#{row[ec]}" if ec && !row[ec].to_s.empty?
      keys << "li:#{row[lc]}" if lc && !row[lc].to_s.empty?
      keys << "nd:#{name}|#{domain}" if !name.empty? && !domain.to_s.empty?
      hit = keys.map { |k| index[k] }.compact.first
      if hit
        merged = kept[hit]
        row.each { |k, v| merged[k] = v if merged[k].to_s.empty? && !v.to_s.empty? }
        dupes << row.merge("duplicate_of_row" => kept_input_row[hit], "input_row" => i + 2)
        keys.each { |k| index[k] ||= hit }
      else
        kept << row
        kept_input_row << i + 2
        keys.each { |k| index[k] = kept.size - 1 }
      end
    end
    report = { input: table.size, kept: kept.size, duplicates: dupes.size,
               columns: { email: ec, linkedin: lc, domain: dc, name: nc || [fc, xc].compact.join("+") } }
    [kept, dupes, report]
  end

  def write_csv(path, rows, headers)
    CSV.open(path, "w") do |csv|
      csv << headers
      rows.each { |r| csv << headers.map { |h| r[h].to_s.empty? ? nil : r[h] } }
    end
  end
end
