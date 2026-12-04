# Third-party intake

Any open-source code, package, binary or agent text (skills, prompts, rules) pulled into the repo passes this rule first. Why: outside code and text can run, call out, or steer agents.

## Rule

- **Pin:** a commit sha or exact version (with its hash where the registry gives one); never a branch, a range or `latest`.
- **Isolate:** fetch into a new empty temp folder; nothing from it is executed, installed or opened as a working directory before the review ends (a repo's own agent folders, e.g. `.claude/skills`, would load).
- **Read code and agent text:** every `SKILL.md`, prompt and markdown an agent will load, not only the code. Look for steering text (ignore rules, push or PR, memory writes, secret handling, "just do it", paid-service routing).
- **Scan:** network calls and outbound URLs, `eval`/`exec`/subprocess, env and secret reads, file writes outside the project, hidden or bidi characters, install hooks (`preinstall`/`postinstall`/`prepare`, setup scripts), minified or generated blobs, binaries.
- **License:** name it, plus commercial terms and telemetry; none stated = all rights reserved, so take ideas only.
- **Vendor, never live:** copy only the needed files. Agent text goes under `.agents/skills/vendor/<name>/` with a `SOURCE.md` (repo, commit, date, license, what was excluded and why, "our rules win" over the vendored text). Check the copied files' hashes against the pinned commit. No live skill installers.
- **Packages:** pinned exact in the manifest and lockfile; no install hooks unless reviewed; the ecosystem's audit (e.g. `npm audit`, `pip-audit`) clean before and after.
- **Ported code:** keep the source's license notice next to the ported piece.
- **Re-audit** on every version bump, with a new row below.

## Audit log

| source | commit / version | used | excluded | findings | license |
|---|---|---|---|---|---|
