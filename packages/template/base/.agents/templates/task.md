---
id: T-NNN
title: <imperative summary>
status: planned  # planned | active | done | dropped (must match the folder)
priority: 2  # 1 high, 2 normal, 3 low
kind: code  # code | docs | design | ops
owner:  # set when claimed
branch:  # task/T-NNN for code tasks
depends: []  # task ids that must be done first
checklist:  # id of the product-checklist.md item this task serves (C3), if any
created: YYYY-MM-DD
updated: YYYY-MM-DD
---

<!-- Boxes: tick `- [x]` the moment a step is done, not at the end. Not applicable → tick it and append ` n/a: <why>`.
     A task moves to done/ only with every box ticked (check_layout.sh refuses an open box there). -->

## Goal
<why this matters, one or two lines; from the owner's confirmed intent (`verify_intent`)>

## Done when
- [ ] <checkable outcome>

## Scope
- allowed: <paths>
- not: <paths or actions>

## Plan
<!-- written on claim: one box per step, small enough to finish in one go -->
- [ ] <step>

## Gates
- [ ] tests for new logic, failing on the old code
- [ ] docs updated
- [ ] Validate green (test count)
- [ ] verified by the orchestrator (`verify_result`)
- [ ] PR merged: #<n> <sha>

## Log
- YYYY-MM-DD <who>: <what happened, evidence>
