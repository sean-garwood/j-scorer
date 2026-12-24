---
name: j-scorer
description: >
  Version facts and gotchas specific to this app's Ruby, Rails, and gem stack.
  Complements the general ruby and rails skills.
when_to_use: >
  Running, testing, or changing j-scorer's config, dependencies, or
  autoloaded code; checking whether a general Ruby/Rails claim applies here.
---

Re-check these against `Gemfile.lock` and `config/` before relying on them; they go stale on every bump.
Agent: update this when stale.

## Stack
- @Gemfile
- Loads only the railties it uses (`config/application.rb`): no Active Storage, Action Cable, Action Mailbox, or Action Text.
- Assets: sprockets 3.7.5, sass-rails 5.1.0, uglifier, jquery-rails. No webpacker.
- Psych isn't in the lockfile, so the bundle uses Ruby 4.0.10's built-in Psych 5.3.1.

## Gotchas
- `config.load_defaults 8.1`; `yjit` is overridden to `false` (`config/application.rb`).
  - `partial_inserts` is `false`: run `heroku restart` after a migration that drops a column.
  - `form_with` is local by default; forms that rely on jquery-ujs/remotipart need `local: false`.
- Non-standard autoload dirs: `app/stats`, `app/serializers`, `app/validators`.
- `config/database.yml` uses YAML aliases (`<<: *default`), which Psych 4 rejects unless Rails loads it with `aliases: true`.
- Reloading uses `config.enable_reloading`, not `cache_classes`.
- `bin/rails test` skips `test/system`. Run those with `bin/rails test:system` (headless Chrome).
- `RAILS_MAX_THREADS` sets the DB pool (`database.yml`) and Puma threads; production pool also reads `DB_POOL`.
- `config/database.yml.travis` is stale Travis CI config.
- Test runs that compile stylesheets print frozen string literal warnings from `sass 3.7.4` (via sass-rails). Harmless on Ruby 4.0; Minitest turns on deprecation warnings.
- A fresh checkout needs `bundle install`: without it, `bin/rails` fails with `Bundler::GemNotFound`.
