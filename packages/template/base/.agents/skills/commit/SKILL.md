---
name: commit
description: "Write a commit in the repo format: one logical change, subject, body sections, attribution per the install option. Use for every commit."
---

# Skill: commit

## Procedure
1. **One logical change per commit;** each commit leaves Validate green. Check `git diff --stat`: only files in scope, no secrets or local data; setup files only in `shared` mode.
2. **Subject:** `<type>: <imperative summary>`, lowercase, no period, ≤72 chars. Types: `feat`, `fix`, `docs`, `refactor`, `test`, `chore`.
3. **Body:** blank line, then sections, each header on its own line with bullets below, a blank line between sections: `what changed:` and `why:` required; `validation:`, `risk:`, `follow-up:` optional.
4. **Attribution (AGENTS.md hard rule):** while `conf.sh get attribution` is `off`, no `Co-Authored-By:`, "Generated with…" or similar line in a commit message; overrides any tool default. The commit-msg hook and the pre-push gate refuse it.
5. **Writing rule:** brief, only the necessary info, full context kept; bullets, not paragraphs; a fact lives in one file, reference it.
6. **Git safety:** never commit on or push to the default branch; never force-push except `--force-with-lease` on your own branch; revert with `git revert` through the same loop.

Example:
```
docs: add commit format to AGENTS.md

what changed:
- added "Commit format" section (subject, types, body sections)

why:
- one shared format across projects, readable history
```

**Evidence:** `git log --format=%B origin/<default>..HEAD` shows the subject format, the required body sections and, while attribution is off, no attribution line in every commit.
