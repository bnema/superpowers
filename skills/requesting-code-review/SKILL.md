---
name: requesting-code-review
description: Use when all implementation work and verification are complete and the whole change needs one final review before completion or merge
---

# Requesting Code Review

Run one final external review over the complete implementation. Do not dispatch implementation reviewers after individual tasks, steps, or phases.

## When to request it

Request the review only after:

- all planned implementation work is complete
- applicable tests, lint, and LSP/type checks are green
- final verification has been run
- the complete diff is ready to assess

This is mandatory before branch completion or merge. It is not a phase checkpoint.

## How to request it

Provide the reviewer with:

- `WHAT_WAS_IMPLEMENTED` — the complete change
- `PLAN_OR_REQUIREMENTS` — the requirements or approved plan
- `BASE_SHA` — the commit before implementation
- `HEAD_SHA` — the final verified commit
- `DESCRIPTION` — a concise summary

Use the template at `requesting-code-review/code-reviewer.md` and dispatch one `softpowers:code-reviewer` reviewer.

The reviewer checks requirements, correctness, tests, security, maintainability, reuse, efficiency, and unnecessary complexity in one pass. It must inspect the actual diff rather than trust implementation reports.

## Acting on findings

- Fix confirmed Critical and Important findings.
- Rerun the applicable tests, lint, and LSP/type checks after fixes.
- Do not automatically dispatch another reviewer. Re-review only when the human explicitly requests it.
- If a finding is invalid, record the technical reason and supporting evidence.

## Review scope

The review covers the whole implementation, not a task or phase. Check:

- requirements and scope discipline
- correctness, error paths, security, and performance
- reuse, unnecessary abstraction, duplication, and file growth
- tests and integration behavior
- documentation and compatibility implications

## Red flags

Never:

- review after every task or phase
- run a spec-compliance reviewer and a separate quality reviewer
- fan out multiple reviewers for the normal final pass
- skip verification because the change looks simple
- treat a reviewer report as proof without checking the code
- claim completion without fresh verification
