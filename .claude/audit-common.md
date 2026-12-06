# Shared audit procedure

Read by `/audit-rails8` and `/audit-consistency` (not a command itself).
Each command supplies its own brief and buckets; everything below is common to both.

## Modes (from `$1`)

- **no argument** → **diff mode**: the current branch's `git diff master...HEAD` plus
  uncommitted `git diff` (restricted further if the command says so). Run
  `git merge-base HEAD master` first; if `master` isn't reachable, audit uncommitted
  `git diff` only and say so. Read surrounding files for context.
- **a path** → **path mode**: every file under `$1`, in full.
- **`full`** → **project mode**: the command's whole surface. Enumerate it first with
  the command's `find`; every listed file must land in a bucket, and the report says
  which buckets ran and confirms they covered the list.

Diff and path mode run inline. Project mode spawns the command's buckets as
`general-purpose` subagents **in parallel, in a single message**, each given its scope
line plus the command's brief verbatim.

`vendor/` is never in scope.

## What every auditor reads

The root `CLAUDE.md` is already in every agent's context (subagents included), so
don't re-read it. Read the nested docs and skills its *Where conventions live* section
lists for your scope. When flagging "code contradicts CLAUDE.md", quote the current
line.

**Out of scope everywhere:** anything `bin/rubocop` flags (CI runs it with
`NewCops: enable`) — and correctness bugs, which are `/code-review`'s job.

## Finding format

Lead with a one-line verdict (clean, or N findings), then per finding:

```
### <severity: blocker | should-fix | nit> — <short title>
- **Where:** `file:line`
- <the command's own fields>
- **Suggested fix:** <one line — but do NOT apply it>
```

Hard rules: read-only — never edit a file; never dump whole files (cite `file:line`);
don't flag pre-existing issues outside your scope; don't manufacture nits; tag
confidence honestly, never implying a check ran when it didn't; never suggest anything
that fights a decision in `CLAUDE.md` (the list in `rails-idioms` → *How to apply* #4).

## Consolidated report (top level only)

1. **Merge** every bucket report, group by severity (blockers first), dedupe.
2. **Ignore list:** `Read` `.claude/audit-ignore.md` and drop every finding matching an
   entry (per its header). Auditors don't apply it themselves — this is the one place.
   If the run is clean only because of it, report how many were suppressed.
3. **Verification:** the command's own verification pass, as that command describes it
   (an agent for `/audit-rails8`, top-level greps for `/audit-consistency`).
4. **Generalization sweep:** a finding proves the pattern exists, not that its
   (scoped) auditor saw every occurrence. For each confirmed finding with a grep-able
   current form, grep the command's whole surface and fold extra occurrences into its
   **Where** list. If a confirmed idiom has no entry in the matching skill, say
   "catalog gap: <idiom>".
5. **Print** the findings with a one-line verdict. Every finding is a suggestion; the
   user picks. The report lives only in this conversation — don't write it to a file.
   If there are blocker/should-fix findings, end with "Want me to apply any of these?"
