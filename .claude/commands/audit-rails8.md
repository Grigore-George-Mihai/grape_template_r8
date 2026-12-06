---
description: Audit code for Rails 8.0/8.1 modernization opportunities — newer APIs, defaults, and idioms the code hasn't picked up yet
argument-hint: "[full | path]  — omit to audit just the current branch's diff"
allowed-tools: Bash(git diff:*), Bash(git log:*), Bash(git status:*), Bash(git merge-base:*), Bash(date:*), Bash(find:*), Agent, Read, Grep, Glob
---

Audit Ruby code for **Rails 8.x modernization opportunities** — older idioms with a
cleaner Rails 8.0/8.1 or ActiveSupport equivalent. Read-only: findings only.

First `Read` `.claude/audit-common.md` and follow it for modes, scope, the finding
format and the consolidated report. This file adds the brief, the buckets and the
verification pass.

## The brief

> You are a Rails 8.x modernization auditor for this Rails 8.1 / Ruby 3.4 API-only app
> (built from a Grape template: Grape + grape-entity, JWT auth via `JwtService`,
> Sidekiq + Redis, no views). Follow `.claude/audit-common.md` → *What every auditor
> reads* and *Finding format*.
>
> Surface places where the code uses an older idiom that has a cleaner Rails 8.0 /
> 8.1 or ActiveSupport / Ruby 3.4 form. **The catalog is the `rails-idioms` skill —
> read it, including *Don't auto-convert*.** On top of it,
> look for what no cop catches:
>
> - `insert_all!` / `upsert_all` (with `:returning`) over `create!` loops of uniform
>   rows, where no validation or callback must run.
> - `ActiveSupport::CurrentAttributes` for request-scoped state threaded by hand.
> - `config.load_defaults` lagging the `rails` minor in `Gemfile.lock`;
>   `Rails.application.deprecators` over `ActiveSupport::Deprecation.new`; leftover
>   Solid Queue / Cache / Cable remnants (their absence is intended — never suggest
>   adding them back).
> - `ActiveJob::Continuable` — only ever a *consideration*: anything Sidekiq-specific
>   (sidekiq-scheduler, `Sidekiq::Job`) stays as is.
> - Anything else from the Rails 8.0 / 8.1 release notes the scope obviously misses.
>
> Grape endpoints are not Rails controllers: `params.expect` and other
> ActionController APIs don't apply there — Grape's `params do … end` declarations and
> `declared(params)` are the equivalent.
>
> Follow the skill's *How to apply* #2: a finding that moves logic to a newer API also
> rewrites the expression into its idiomatic form.
>
> Fields per finding: **Current idiom**, **Rails 8.x equivalent**, **Why it's better**,
> **Confidence** — `high` for established idioms (`squish`, `Data.define`, endless
> methods…), `low — needs verifier` (say why) for anything novel or
> version-uncertain. Never drop a real finding for lack of verification.
> Severity: **blocker** deprecated and soon removed; **should-fix** clean win, no
> behavior change; **nit** stylistic.

## Buckets (project mode)

Surface: `find app config lib \( -name '*.rb' -o -name '*.rake' -o -name '*.tt' \) | sort`.

1. **API** — `app/api/` (resources, entities, root), `app/controllers/`
2. **Models, services & jobs** — `app/models/`, `app/services/`, `app/jobs/`,
   `app/sidekiq/` (if present), `app/mailers/`
3. **Config & lib** — `config/`, `lib/` (including the `grape_resource` generator
   templates, whose output must stay idiomatic too)

## Verification pass

Send every `low — needs verifier` finding, plus any whose proposed syntax you don't
recognize as current, to **one** `rails8-verifier` agent (old idiom paired with its
replacement). Drop what it rejects, fold its notes into the rest; don't round-trip the
self-evident idioms. If it's unavailable, say so and mark those findings
`verifier-unconfirmed`.
