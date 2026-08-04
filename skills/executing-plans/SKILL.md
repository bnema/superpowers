---
name: executing-plans
description: Use when you have a written implementation plan to execute in a separate session with verification checkpoints
---

# Executing Plans

Execute a written plan in order, verify each step, ship any planned stack layers, and run one final implementation review before completing the branch.

This is delegated implementation. Use it only when the human chooses to have the agent implement the plan. If subagent dispatch is available, prefer `subagent-driven-development`; use this skill as the inline fallback.

**Announce at start:** “I'm using the executing-plans skill as delegated implementation for this plan.”

## Step 1: Establish the workspace

For a plan with two or more phases, use the stack workflow described by `gh-stack`. The plan names each phase branch. Read the `gh-stack` skill before running stack commands, initialize only the first branch, and add later branches when their phases start. Do not build all phases on one branch and split them afterward.

For a single-phase plan:

1. Resolve the default branch (`origin/HEAD`, then `main`/`master`).
2. Check the current branch.
3. On the default branch, ask whether to use a new worktree or new branch.
4. On another branch, offer continue here, a new worktree, or a new branch.
5. For a new branch, ask for the new branch name and, if the working tree is dirty, warn before proceeding.
6. For a new worktree, use `using-git-worktrees`.
7. Never start implementation on the default branch without explicit consent.

## Step 2: Load the plan

Read the plan once. Check its requirements, dependencies, files, commands, and acceptance criteria. Raise blocking concerns before implementation; otherwise track live progress separately from the canonical plan.

## Step 3: Execute

For each phase and sub-task:

1. Follow the plan exactly.
2. After each implementation step, run the applicable **tests, lint, and LSP/type checks**. If a project does not configure one of these checks, skip it; do not invent a command.
3. Continue to the next ready step only when every configured check is green.
4. If a check fails, stay on the current step and fix the failure.
5. When all tasks in a phase are complete, run its contract: the phase branch builds, the full applicable suite is green, and it does not depend on a later phase.
6. Do not dispatch an implementation reviewer at the task or phase boundary.
7. For a stack, commit and ship the verified phase using the `gh-stack` workflow before starting the next phase.

A phase contract is a verification checkpoint, not a review gate.

## Step 4: Complete the work

After all phases are complete and final verification is green:

1. Run exactly one `softpowers:requesting-code-review` review over the entire implementation.
2. Fix confirmed findings and rerun the applicable tests, lint, and LSP/type checks. Do not automatically dispatch another reviewer.
3. Use `softpowers:finishing-a-development-branch` to complete the branch.

## Stop and ask

Stop when a check fails repeatedly, a requirement is unclear, a dependency is missing, the plan is internally inconsistent, or you cannot safely determine the next action. Do not guess through a blocker.

## Remember

- Read the plan once, then work from the extracted requirements.
- Keep the plan unchanged; track progress outside it.
- Preserve dependency order and parallel-file boundaries.
- Verification happens after each step; implementation review happens once, after all phases.
- Do not claim completion without fresh verification.
