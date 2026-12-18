source "https://rubygems.org"

ruby File.read(File.join(__dir__, ".ruby-version")).strip

gemspec

gem "puma"
gem "sqlite3"
gem "propshaft"
gem "importmap-rails"

group :development, :test do
  gem "appraisal"
  gem "erb_lint", require: false
  gem "standard"
end

group :test do
  gem "simplecov", require: false
  # Chrome 158 support is merged but unreleased after 3.40.0 (teamcapybara/capybara#2868)
  gem "capybara", github: "teamcapybara/capybara", ref: "2171fc39b83c8711bd7d9db84785e729f4c5f466"
  gem "selenium-webdriver"
end

gem "stimulus-rails", "~> 1.3"
