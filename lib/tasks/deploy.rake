namespace :deploy do
  # The test suite never loads production.rb. Heroku runs this as the release phase.
  desc 'Boot the app in production and fail on errors or deprecation warnings'
  task :check do
    require 'open3'

    out, status = Open3.capture2e(
      { 'RAILS_ENV' => 'production', 'SECRET_KEY_BASE_DUMMY' => '1' },
      'bin/rails', 'runner', 'puts :booted',
      chdir: Rails.root.to_s
    )
    # Only warnings raised while gems load reach this output; production
    # silences the rest.
    abort "production boot failed:\n#{out}" unless status.success? && out.include?('booted')
    abort "deprecation warnings during boot:\n#{out}" if out.include?('DEPRECATION WARNING')

    puts 'production boots'
  end
end
