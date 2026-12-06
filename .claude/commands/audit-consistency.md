---
description: Audit code for stale gates, dead/unused code, and drift from CLAUDE.md — the branch diff, a path, or the whole project
argument-hint: "[full | path]  — omit to audit just the current branch's diff"
allowed-tools: Bash(git diff:*), Bash(git log:*), Bash(git status:*), Bash(git merge-base:*), Bash(date:*), Bash(find:*), Agent, Read, Grep, Glob
---

Audit code for **internal inconsistency** — the class of problem no test catches
because the code is internally consistent, just stale. Read-only: findings only.

First `Read` `.claude/audit-common.md` and follow it for modes, scope, the finding
format and the consolidated report. This file adds the brief, the buckets and the
dead-code verification.

## The brief

> You are a consistency auditor for this Rails 8.1 API-only app (built from a Grape
> template: Grape + grape-entity, JWT auth via `JwtService`, Sidekiq + Redis, no
> views). Follow `.claude/audit-common.md` → *What every auditor reads* and *Finding
> format*. Read enough sibling files to judge your scope.
>
> Hunt for:
>
> - **Stale gates / leftover conditions** — a check (`admin?`, a `nil` guard, a
>   `rescue`) an earlier refactor made meaningless. Cross-reference siblings: a fix or
>   helper one sibling (resource, entity, service, job) adopted and the others didn't
>   is drift — compare any file in scope with two of its siblings. The `grape_resource`
>   generator templates (`lib/generators/grape_resource/templates/`) are siblings of
>   every resource, entity and resource spec: drift between them and the hand-written
>   files counts.
> - **Code that contradicts CLAUDE.md**, and **CLAUDE.md prose that's wrong** (behaviour
>   or counts the code contradicts).
> - **Convention drift** from CLAUDE.md and `spec/CLAUDE.md` (`ErrorHandler` for rescued
>   errors, `authenticate_request!` / `current_user`, `paginated_response`, entities for
>   every response, hash enums, RSpec style).
> - **Dead / unused code**: unreferenced methods, scopes, constants, `case` arms or
>   arguments; code used **only by specs** (flag distinctly); unmounted resources
>   (check `app/api/v1/api.rb`); unused entities; dead i18n keys (skip framework
>   trees); unused gems (mind railtie-only and `require: false` CLI gems); unused
>   `db/schema.rb` columns (never propose an auto-drop).
>   You see a slice of the repo: tag every dead-code finding **`scoped`** and give the
>   grep you ran; the top level verifies it repo-wide.
>
> Fields per finding: **What's stale**, **Proof** (the sibling code or CLAUDE.md line).

## Buckets (project mode)

Surface: `find app config lib -type f | sort`.

1. **API, models, services & jobs** — `app/api/`, `app/controllers/`, `app/models/`,
   `app/services/`, `app/jobs/`, `app/sidekiq/` (if present), `app/mailers/`
2. **Config, lib, dependencies & schema** — `config/`, `lib/`, `Gemfile`, `db/schema.rb`

## Dead-code verification (top level, before printing)

Grep each `scoped` dead-code finding once across `app/`, `spec/`, `config/`, `lib/`,
`db/schema.rb` and `Gemfile`. Drop it if real use turns up; otherwise keep it
with that grep as proof. If you act on one later, run the full suite before committing.
