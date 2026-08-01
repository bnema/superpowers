---
name: executing-plans
description: Use when you have a written implementation plan to execute in a separate session with review checkpoints
---

# Executing Plans

## Overview

Load plan, review critically, execute phases and their sub-tasks, ship each phase as its own pull request, report when complete. Review gates belong at the end of each phase, not after every task/sub-task.

This is a delegated implementation mode. Use it only when the human explicitly chooses to have the agent implement the plan rather than using `softassist`.

**Announce at start:** "I'm using the executing-plans skill as delegated implementation for this plan."

**Note:** This is the inline fallback for delegated implementation. If the human chose delegated implementation, first inspect the session's subagent and workflow tools. If subagent dispatch is available, prefer `softpowers:subagent-driven-development`, where the controller builds an internal dependency schedule from the plan without rewriting it and uses parallel waves when the harness supports them. If subagents are unavailable, use this skill. If the human wants to stay the primary implementer, use `softassist` instead.

## The Process

### Step 1: Establish Workspace

A plan with two or more phases ships as a stack of pull requests, one per phase, and the plan already names the branch for each phase in its `Goal:` line. Follow Step 1a for those plans. Use Step 1b only for a single-phase plan.

#### Step 1a: Stacked plan

1. **REQUIRED SUB-SKILL:** read the `gh-stack` skill before running any stack command. It owns the command surface, the non-interactive flags, and the exit codes. Do not guess them and do not restate them here.
2. Preflight, before touching any code:
   - `gh auth status`
   - `gh extension list` and confirm `github/gh-stack` is present
   - `git config rerere.enabled true`
   - if more than one remote exists, `git config remote.pushDefault origin`
   If the extension is missing, stop and give the human `gh extension install github/gh-stack`. Do not fall back to a single branch: the plan's phase boundaries assume a stack, and building the whole thing on one branch then splitting it afterwards is what this workflow exists to prevent.
3. Ask where the stack lives: `New worktree` (use `softpowers:using-git-worktrees`) or the current directory. There is no branch-name question; the plan names the branches.
4. `gh stack init <phase 1 branch name from the plan>`. The stack roots on the repository default branch unless the human wants another base.
5. Do not create the later phase branches now. Each one gets added when its phase starts.

#### Step 1b: Single-phase plan

1. Determine the repository default branch if possible. If it cannot be detected reliably, treat `main` and `master` as the default-branch candidates.
2. Determine the current branch before starting implementation
3. If already told which workspace mode to use, follow it
4. Otherwise ask:
   - On the default branch: `New worktree` or `New branch here`
   - On any other branch: `Continue here`, `New worktree`, or `New branch here`
5. For `New worktree`: use `softpowers:using-git-worktrees`
6. For `New branch here`:
    - Ask for the new branch name before creating it
    - Check whether the working tree is dirty
    - If dirty, warn that uncommitted changes will remain in the current directory after the branch switch and ask whether to continue
    - Create and switch to the fresh branch in the current directory only after confirmation
7. For `Continue here`: verify the current branch is not the default branch, then proceed in place

### Step 2: Load and Review Plan
1. Read plan file
2. Review critically - identify any questions or concerns about the plan
3. If concerns: Raise them with your human partner before starting
4. If no concerns: Create TodoWrite and proceed

### Step 3: Execute Phases

For each phase:
1. Mark the phase as in_progress
2. Follow each sub-task exactly (plan has bite-sized sub-tasks)
3. Run verifications as specified
4. At the phase checkpoint, run the two-stage review: spec compliance first, then simplification/code quality only after spec compliance passes and verification is green. Do not dispatch reviewers after individual sub-tasks unless the plan defines that sub-task as its own phase.
5. Fix review findings and re-review until both phase reviews pass
6. Ship the phase (stacked plans only, see below)
7. Mark the phase as completed

### Step 3b: Ship Each Phase

A stacked plan ships one pull request per phase, at the end of that phase, before the next phase starts. Nothing about this is deferred to the end of the plan. An agent that builds every phase first and splits the branch afterwards produces PRs that don't build and PRs whose supporting logic lands three layers too high.

After both phase reviews pass:

1. Run the phase's contract task from the plan and confirm all of it:
   - the phase branch builds on its own
   - the full test suite passes, not only the tests this phase added
   - reading the branch diff, nothing here names a symbol, file, migration, or config key that a later phase introduces
   Do not ship on a red contract. A failure here means the phase boundary is wrong, not that the check is too strict.
2. Commit the phase.
3. `gh stack submit --auto --open` to push the branch and open its pull request. `submit` sets the base to the branch below and links the stack on GitHub.
4. `gh pr edit` to set the title and body the plan specifies. `submit` auto-generates both and has no flag to override them.
5. `gh stack add <next phase branch name from the plan>` and continue with the next phase.

Do not wait for review or merge. The human reviews the open PRs asynchronously while later phases get built on top.

If `gh stack submit` exits 9, stacked PRs are not enabled on the repository. Stop and tell the human, since every later phase depends on this working.

### Step 3c: A Phase Needs Something From a Lower Phase

This happens when the plan's ordering was wrong, and it is the failure that makes a stack fall apart. **Never patch around it at the current layer.** Code committed to the wrong branch lands in the wrong pull request: the lower PR is missing what it needs, and the higher PR carries a diff nobody expected to review there.

Follow the mid-stack change workflow in the `gh-stack` skill: navigate down to the branch where the change belongs, commit it there, rebase the branches above, then return to where you were.

Then do two more things:

- Re-run the contract for every phase that already shipped and got rebased. Its PR changed.
- Tell the human that the plan's phase ordering has a defect, name which dependency belongs in which phase, and fix the plan file. Otherwise the same inversion comes back on the next run.

### Step 4: Complete Development

After all phases complete and verified:
- Announce: "I'm using the finishing-a-development-branch skill to complete this work."
- **REQUIRED SUB-SKILL:** Use softpowers:finishing-a-development-branch
- Follow that skill to verify tests, present options, execute choice

## When to Stop and Ask for Help

**STOP executing immediately when:**
- Hit a blocker (missing dependency, test fails, instruction unclear)
- Plan has critical gaps preventing starting
- You don't understand an instruction
- Verification fails repeatedly

**Ask for clarification rather than guessing.**

## When to Revisit Earlier Steps

**Return to Review (Step 2) when:**
- Partner updates the plan based on your feedback
- Fundamental approach needs rethinking

**Don't force through blockers** - stop and ask.

## Remember
- Review plan critically first
- Follow plan steps exactly
- Don't skip verifications
- Run review gates at phase boundaries, not after every task/sub-task
- Ship each phase as its own pull request at the end of that phase, never by splitting a finished branch afterwards
- A change belongs in the branch that owns it, even when you notice it three layers up
- Reference skills when plan says to
- Stop when blocked, don't guess
- Never start implementation on the default branch without explicit user consent

## Integration

**Required workflow skills:**
- **gh-stack** - REQUIRED for any plan with two or more phases; owns every stack command this skill refers to
- **softpowers:using-git-worktrees** - REQUIRED only when the chosen workspace mode is `New worktree`
- **softpowers:writing-plans** - Creates the plan this skill executes
- **softpowers:finishing-a-development-branch** - Complete development after all phases
