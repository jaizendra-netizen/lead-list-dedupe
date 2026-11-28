Gem::Specification.new do |s|
  s.name = "lead-list-dedupe"
  s.version = "1.0.0"
  s.summary = "Ruby CLI that normalises and de-duplicates a CSV lead list by email, canonical LinkedIn URL and name plus domain, filling blanks from the re"
  s.description = "Ruby CLI that normalises and de-duplicates a CSV lead list by email, canonical LinkedIn URL and name plus domain, filling blanks from the removed duplicates."
  s.authors = ["Jainendra Ojha"]
  s.email = ["account@onegtmlab.dev"]
  s.license = "MIT"
  s.homepage = "https://www.onegtmlab.dev/tool-directory/sourcing"
  s.metadata = { "source_code_uri" => "https://github.com/jaizendra-netizen/lead-list-dedupe" }
  s.required_ruby_version = ">= 2.7"
  s.files = Dir["lib/**/*.rb", "bin/*", "LICENSE", "README.md"]
  s.bindir = "bin"
  s.executables = ["lead-list-dedupe"]
end
