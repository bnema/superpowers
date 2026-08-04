---
name: subagent-driven-development
description: Use when executing phased implementation plans with sub-tasks in the current session
---

# Subagent-Driven Development

Execute a phased plan with a fresh implementer for each sub-task, shared dependency scheduling, verification after each step, and one final review after the complete implementation.

Use this only when the human explicitly chooses delegated implementation. For the default human-led path, use `softassist`.

**Core principle:** delegate implementation work, keep each dispatch narrowly scoped, run the applicable tests, lint, and LSP/type checks before moving on, and do not spend review tokens at phase boundaries.

## Process

1. **Establish the workspace.** Never implement on `main`/`master`. Use the plan's branch/worktree instructions. A multi-phase plan may still ship one stack layer per phase, but shipping is not a review gate.
2. **Discover the session.** Identify available subagent tools, concurrency, agent profiles, result handling, and working-directory behavior. Do not assume Claude `Task` semantics in another harness.
3. **Read the plan once.** Extract phases, tasks, files, dependencies, commands, and acceptance criteria. Build an internal dependency DAG and execution waves without rewriting the canonical plan.
4. **Dispatch ready work.** Give each implementer its complete task text, relevant phase context, claimed files, dependencies, and conflict boundaries. Never make it rediscover the plan.
5. **Verify before continuing.** After each implementation step or sub-task, run the project's applicable tests, lint, and LSP/type checks. If every configured check is green, continue to the next ready step. If a check fails, stay on the current step and fix it.
6. **Complete each phase.** When all phase tasks are done, run the phase contract: the phase branch builds, the full applicable suite is green, and the diff does not depend on a later phase. Do not dispatch a phase reviewer.
7. **Finish the plan.** After every phase is complete and final verification is green, dispatch exactly one `softpowers:code-reviewer` against the whole implementation. Fix confirmed findings, rerun verification, and do not dispatch another reviewer unless the human explicitly asks. Then use `softpowers:finishing-a-development-branch`.

## Workspace setup

For a plan with multiple phases, use the stack workflow described by `gh-stack` and the branch names in the plan. Do not create later phase branches early. Ship a phase only after its verification contract is green; never split a completed multi-phase branch afterward.

For a single-phase plan:

1. Resolve the default branch (`origin/HEAD`, then `main`/`master`).
2. On the default branch, ask whether to use a new worktree or new branch.
3. On another branch, offer continue here, a new worktree, or a new branch.
4. For a new branch, ask for the new branch name and, if the working tree is dirty, warn before creating it.
5. For a new worktree, use `using-git-worktrees`.

## Execution discipline

- Keep the canonical plan unchanged; track live progress separately.
- Treat shared files, generated files, migrations, lockfiles, snapshots, and global config as conflicting work.
- Run independent work in parallel only when the harness and file claims make it safe. Never mix waves from different phases.
- Use the least powerful model that can handle the task; reserve the strongest available model for the single final review.
- A dispatch describes one task, not the session's accumulated history. Pass full task text directly; do not make the implementer read the plan file.
- Implementers must not dispatch subagents. The controller owns delegation and the final review.
- Each implementer tests, verifies, commits, and reports before its result is integrated.

## Implementer status

- **DONE:** Verify the reported files and checks, then mark the task complete and unblock ready work.
- **DONE_WITH_CONCERNS:** Read the concern. Resolve correctness or scope issues before unblocking; carry observations into the final review.
- **NEEDS_CONTEXT:** Supply the missing requirements and re-dispatch.
- **BLOCKED:** Change the context, model, or task split before retrying. Do not force a blocked implementer through.

## Final review

Use `skills/requesting-code-review/code-reviewer.md` with:

- `WHAT_WAS_IMPLEMENTED`: the complete implementation and any fixes
- `PLAN_OR_REQUIREMENTS`: the full plan or requirements
- `BASE_SHA`: the commit before implementation
- `HEAD_SHA`: the final verified commit
- `DESCRIPTION`: the complete change

The reviewer checks requirements, correctness, tests, security, maintainability, reuse, and unnecessary complexity in one pass. This is the only external implementation review in the workflow. A review finding is not permission to start a new review loop: fix it, verify it, and report the result.

## Red flags

Never:

- start implementation on `main`/`master` without explicit consent
- dispatch reviewers after a task or phase
- require spec-compliance or code-quality reviewers at phase boundaries
- make a green task wait for a reviewer before the next task
- skip applicable tests, lint, or LSP/type checks
- make an implementer dispatch another subagent
- rewrite the canonical plan just to schedule parallel work
- run two conflicting implementers against the same files
- open or ship a phase with a red contract
- claim completion without fresh verification

## Required references

- `./implementer-prompt.md` — implementer dispatch template
- `skills/requesting-code-review/code-reviewer.md` — the single final review template
- `softpowers:finishing-a-development-branch` — branch completion after the final review
- `softpowers:test-driven-development` — use when the plan requires TDD
- `softpowers:using-git-worktrees` — use only when a new worktree is selected
