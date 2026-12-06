# Audit ignore list

Findings the user has **deliberately declined**. The audit commands
(`/audit-rails8`, `/audit-consistency`) read this file and MUST NOT
re-report anything that substantially matches an entry below.

- **Match on `file + rule`, not line number** — line numbers drift on every edit.
- An ignored finding is a **settled decision, not a miss** — don't re-surface it,
  don't "remind" about it.
- To un-ignore, **delete the entry**. That's the only way something comes back.
- Tracked in git so the decisions are shared and reviewable.
- Entry shape: `## <file or area> — <rule>`, then **Finding**, **Decision** (with the
  reason) and **Added** (date) bullets.

---

_No entries yet._
