---
name: heroku
description: >
  Heroku platform facts: deploys, rollback, pipelines,
  Postgres backups, memory (R14), Ruby versions, buildpacks, SendGrid.
  Backed by saved Dev Center articles in references/.
when_to_use: >
  Planning or explaining a Heroku deploy, rollback, backup, config var,
  buildpack, or dyno change for j-scorer; reading Heroku error codes or
  metrics; checking a Heroku claim before telling the user.
---

Facts below are distilled from `references/*.md` (Dev Center, fetched
2026-11-29). Each file starts with its `Source:` URL. Read the reference
before relying on a fact for something irreversible.

Refresh or add articles with `scripts/heroku-docs` (`-l` to list, `-k slug`
to add, `-f` to refetch). It reads `references/sitemap.xml`. Network access
from Claude is usually denied; ask the user to run it.

`references/` is git-ignored (Heroku owns the text). On a fresh clone it is
empty; the user rebuilds it with:

```sh
mkdir -p .claude/skills/heroku/references
curl -sL https://devcenter.heroku.com/sitemap.xml \
  -o .claude/skills/heroku/references/sitemap.xml
.claude/skills/heroku/scripts/heroku-docs
```

## j-scorer specifics

App names, plans, dynos, current state and the runbook live in `.deploy.md`
at the repo root (git-excluded). Read it before advising on a deploy. The
user runs every `heroku` command; Claude's are denied, so hand over the
command instead.

## Deploying (`git.md`, `pipelines.md`)

- The remote picks the app; the branch picks whether it builds. Each app has
  its own git repo (`https://git.heroku.com/<app>.git`) with its own
  `master`. `git push staging dev:master` deploys staging only.
- `bin/deploy` (`git push heroku master`) assumes a remote named `heroku`,
  which `heroku git:remote` creates by default. This clone has none.
- Heroku builds only pushes to the remote's `main` or `master`. Push other
  branches with `git push <remote> dev:master`; pushing to another remote
  branch does nothing.
- A failed build creates no release; the running app is untouched.
- "Promote" copies staging's built slug to all production apps, without
  rebuilding. If staging is stale, promoting ships old code. Push to each app
  instead.

## Releases and rollback (`releases.md`)

- Every deploy, config var change, and add-on change creates a release and
  restarts the app.
- `heroku rollback v<N>` (alias `releases:rollback`) makes a new release
  with release N's slug and its config vars, including add-on config vars.
  - Gotcha: rolling back past a `config:set` (e.g. `MALLOC_ARENA_MAX`) undoes
    that setting too.
- Rollback does not touch add-on provisioning, database contents, or the
  Heroku git repo. Heroku prefers `git revert` + redeploy; rollback is a
  temporary fix.
- Release artifacts expire once older than 30 days and more than 20
  releases back. The current release is always kept, so rolling back to the
  release that was live right before a deploy works.
- Buildpacks are app settings, not part of a release. A rollback restores the
  old slug (built with the old buildpacks); the next build uses the current
  list.

## Postgres backups (`heroku-postgres-backups.md`, `heroku-postgres-data-safety-and-continuous-protection.md`)

- Essential tier has no point-in-time rollback, forks, or followers.
  Heroku's physical "continuous protection" exists but you can't restore from
  it yourself. Logical backups (`pg:backups`) are the only restore path.
  - The "continuous protection is already enabled" warning on
    `pg:backups:capture` does not mean rollback is available.
- Manual backups kept on Essential: 5.
- Scheduled (`pg:backups:schedule DATABASE_URL --at '02:00 America/Los_Angeles'`):
  Essential keeps 7 daily + 1 weekly.
  - No failure notifications. Check `heroku pg:backups -a <app>`
    (`scripts/check-backups`).
  - The schedule is tied to the attachment name; changing plan tier or
    swapping databases can drop it.
- `pg:backups:restore <id> DATABASE_URL` deletes all data in the target
  first. Cross-app: `pg:backups:restore <app>::<backup-id> DATABASE_URL -a <staging-app>`
  copies real user data into staging.
- `pg:backups:download <id>` for an off-Heroku copy.

## Memory and R14 (`error-codes.md`, `ruby-memory-use.md`, `tuning-glibc-memory-behavior.md`)

- R14: over quota, dyno swaps, slower. R15: vastly over, dyno is SIGKILLed.
- Heroku sets `MALLOC_ARENA_MAX=2` only on apps created after 2019-09-24.
  Older apps run with glibc's default of 8 × cores arenas. Check with
  `heroku run 'echo $MALLOC_ARENA_MAX' -a <app>`.
- Heroku's fixes, in order: `MALLOC_ARENA_MAX=2`, then lower
  `WEB_CONCURRENCY` (`config/puma.rb` defaults to 2 workers), then jemalloc
  buildpack or a bigger dyno.
- H27: client closed the connection before the response. H12: request over
  30 s. H14: no web dynos running (expected on staging at `web=0`).

## Ruby versions (`ruby-support-reference.md`)

- Ruby 3.3.14 is available on heroku-22, -24, and -26.
- Heroku follows Ruby Core's support policy; EOL series (3.2 and older) stay
  installable at your own risk.
- The buildpack reads the version from `Gemfile.lock` (`RUBY VERSION`).

## Buildpacks (`managing-buildpacks.md`)

- `heroku buildpacks -a <app>` lists; `buildpacks:remove <url> -a <app>`
  removes; `buildpacks:add --index 1 <url>` puts one back first.
- Changes apply on the next build, not to the running slug.

## Dyno tiers and Postgres plans (`dyno-tiers.md`, `eco-dyno-hours.md`, `heroku-postgres-plans.md`, `usage-and-billing.md`)

- Eco is a dyno tier only. Cheapest Postgres is `essential-0`: 1 GB,
  4,000 tables, 20 connections.
- Eco dynos: only for personal apps, not apps in a Heroku Team. Both
  j-scorer apps are in `j-scorer-team`, so Eco is not an option.
  - $5/month for a 1000-hour pool shared across the account; web dynos sleep
    after 30 min without traffic.
- Dynos bill per second of wall-clock time while scaled above 0. `web=0`
  costs nothing.
- Postgres versions (`heroku-postgres-version-support.md`): 18 is the
  default for new databases; 17 is supported until Q3 2028. Older versions
  need `heroku addons:create heroku-postgresql:<plan> -a <app> -- --version=17`
  (`provisioning-heroku-postgres.md`). Add-on options go after a bare `--`.
- `app.json` (`app-json-schema.md`) is read only when creating an app
  (review apps, Heroku CI, app setups), never on a `git push` or a manual
  `addons:create`. Its add-on `options.version` pins Postgres only there.
- Data add-ons bill per second from creation to destruction, whether or not
  a dyno runs. Destroying one destroys its data.

## Maintenance mode (`maintenance-mode.md`)

- `heroku maintenance:on|off -a <app>`: router serves a maintenance page;
  dynos keep running and billing. Use before a database restore.

## SendGrid (`sendgrid.md`)

- SMTP login is username `apikey`, password `SENDGRID_API_KEY`, which
  matches `config/environments/production.rb`. The add-on's
  `SENDGRID_USERNAME`/`SENDGRID_PASSWORD` do not work for SMTP.
- `heroku addons:open sendgrid -a <app>` opens the account via Heroku SSO.
