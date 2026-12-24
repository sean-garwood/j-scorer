# rubocop:disable Naming/FileName
source 'https://rubygems.org'

ruby file: '.ruby-version'
gem 'rails', '~> 7.2'

# Temporary fix until Rails >= 7.0.1:
gem 'net-imap'
gem 'net-pop'
gem 'net-smtp'

# Use postgresql as the database for Active Record
gem 'pg', '~> 1.4'
# Use SCSS for stylesheets
gem 'sass-rails', '~> 5.0'
# Use Uglifier as compressor for JavaScript assets
gem 'uglifier', '>= 1.3.0', group: :production
# Use CoffeeScript for .coffee assets and views
# gem 'coffee-rails', '~> 4.1.0'
# See https://github.com/rails/execjs#readme for more supported runtimes
# gem 'therubyracer', platforms: :ruby

# Use jquery as the JavaScript library
gem 'jquery-rails'
gem 'jquery-ui-rails'

# Turbolinks makes following links in your web application faster. Read more: https://github.com/rails/turbolinks
# gem 'turbolinks'
# Build JSON APIs with ease. Read more: https://github.com/rails/jbuilder
gem 'jbuilder', '~> 2.0'
# bundle exec rake doc:rails generates the API under doc/api.
# gem 'sdoc', group: :doc

# Use ActiveModel has_secure_password
gem 'bcrypt', '~> 3.1.22'

group :development, :test do
  # TODO: add when feasible
  # gem 'rubocop', '~> 1.92'
  # gem 'rubocop-rails', '~> 1.92'
end

group :development do
  gem 'bundler-audit', '>= 0.9.3'
  # Access an IRB console on exception pages or by using <%= console %> in views
  gem 'web-console'

  # TODO: check if needed: required for update task to Rails 6.0
  gem 'listen'
end

group :test do
  # System tests: drive headless Chrome
  # Unreleased fix for Chrome 158+. TODO: Use the 3.41 release once it is out:
  # https://github.com/teamcapybara/capybara/issues/2879
  gem 'capybara', git: 'https://github.com/teamcapybara/capybara.git',
                  ref: '0a1a87bbcee0b1380e3aa547cabc062e35946fdb'
  gem 'minitest-rails', '~> 7.2'
  # The assigns and assert_template methods have been moved here
  gem 'rails-controller-testing'
  gem 'selenium-webdriver'
end

gem 'puma', '~> 8.1'

gem 'rack-attack', '~> 6.8'
# By default, this will create a 15-second timeout.
# On j-scorer.com, it is set to 25 seconds via an environment variable
gem 'rack-timeout'

# Use Bootstrap to make things look prettier
gem 'bootstrap-sass', '~> 3.4.1'
# And a date-time-picker for convienient, er, date and time picking...
# Freezing this at 4.17.37, as 4.17.43 causes JS error "newZone() expects
# a string parameter", crashing the Game page. TODO: Investigate this.
gem 'bootstrap3-datetimepicker-rails', '4.17.37'
gem 'momentjs-rails', '>= 2.9.0'

# Allow for dynamic default values, like setting show_date and date_played
# to the date/time the game is created.
gem 'default_value_for', '~> 4.0'

# Allow for convenient(-ish) customization of the data displayed
# by "render :json".
gem 'active_model_serializers', '~> 0.10.10'

gem 'pagy', '~> 4.11'

# Enable backup and restore operations to be backgrounded.
gem 'activejob-status', '~> 0.1.6'
gem 'remotipart', '~> 1.4.4'
# rubocop:enable Naming/FileName

gem 'brakeman', '~> 8.1', group: :development

# Sprockets is optional as of Rails 7.0
# https://guides.rubyonrails.org/upgrading_ruby_on_rails.html#sprockets-is-now-an-optional-dependency
#
# sass-rails (5.1.0) depends on sprockets-rails (>= 2.0, < 4.0)
gem 'sprockets-rails', '< 4.0'
