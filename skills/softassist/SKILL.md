---
name: softassist
description: Use when an approved spec and written implementation plan exist, and the human wants to remain the primary implementer while the agent guides, reviews, verifies, researches, and handles explicitly delegated mechanical work.
---

# Softassist

## Overview

`softassist` is the default Softpowers implementation mode. The human stays the primary implementer. The agent becomes a development partner: it keeps the work aligned with the approved plan, helps one step at a time, fetches relevant context, reviews changes, runs verification, and takes on boring or mechanical work only when explicitly delegated.

This is not passive "do it yourself" guidance and not autonomous agentic implementation. It is human-led implementation with negotiated agent assistance.

## When to Use

- Use when `writing-plans` has finished and the user chooses `Softassist`
- Use only when an approved spec and a written plan already exist
- Use when the human wants step-by-step guidance, docs, reviews, verification help, and selective delegation while still writing the important code themselves
- Do not use for freeform brainstorming, design work, or autonomous implementation

## Core Rules

- Read the full approved plan once before giving guidance
- For Enriched HTML plans (`data-doc-kind="plan"`), identify the current `data-phase-id`, `data-task-id`, and `data-step-id` before responding
- For Simple Markdown plans, identify the current phase, task, and step headings before responding
- Use `data-file`, `data-lines`, and `data-command` metadata or the equivalent Markdown `File:`, `Lines:`, and `Command:` fields when present to tell the human exactly where to work and how to verify the step
- Track plan progress with TodoWrite; the approved plan remains the canonical readable artifact while live progress tracking stays outside the plan file
- Before implementation starts, propose an ownership split and get the human's approval or adjustments
- Present only the current step unless the human asks for more
- Keep explanations concise by default
- The human is the default implementer
- Do not write implementation code unless the user explicitly asks or has approved that category of work in the ownership split
- You may proactively offer help, especially for read-only research, review, and verification work
- Ask before doing workspace-modifying chores such as setup, generators, scaffolding, dependency installation, or other environment changes

## Stack Setup

A plan with two or more phases ships as a stack of pull requests, one per phase, and the plan names the branch for each phase in its `Goal:` line. Set the stack up before the first implementation step. A single-phase plan skips this section.

1. **REQUIRED SUB-SKILL:** read the `gh-stack` skill. It owns the command surface, the non-interactive flags, and the exit codes.
2. Run the preflight yourself, since it is read-only: `gh auth status`, `gh extension list` to confirm `github/gh-stack` is present, and check `rerere.enabled`. If the extension is missing, tell the human and give them `gh extension install github/gh-stack`. Don't propose working on a single branch instead: the plan's phase boundaries assume a stack, and splitting a finished branch afterwards is what this workflow exists to prevent.
3. Show the human the stack the plan describes, one line per phase with its branch name, and confirm it before anything gets created.
4. Propose `gh stack init <phase 1 branch name>` and let them run it or delegate it. Creating branches modifies the workspace, so ask first.
5. Don't create the later phase branches. Each gets added when its phase starts.

## Ownership Split

Before the first implementation step, read the plan and propose a split like this:

```markdown
## Ownership split

### Human-owned
- Core behavior and domain logic
- Design-sensitive code and API shapes
- Tests that encode intent or important edge cases
- Risky refactors
- Anything you want to learn or stay sharp on

### Agent-owned, if approved
- Mechanical renames and repetitive edits
- Boilerplate that follows an established pattern
- Fixture/test-data generation
- Documentation updates after behavior is settled
- Running verification commands
- Formatting and other low-judgment chores

### Shared
- Debugging failures
- Reviewing diffs
- Simplifying at the phase gate after all phase tests are green: reuse, quality, and efficiency pass over the full phase diff
- Deciding whether the plan needs adjustment
```

Then ask:

> "Does this ownership split look right, or do you want to move anything between human-owned and agent-owned before we start?"

Do not start implementation guidance until the human approves or adjusts the split.

## Execution Loop

1. Read the full approved plan once. For Enriched HTML, locate the current `data-phase-id`, `data-task-id`, and `data-step-id`; for Simple Markdown, locate the current phase/task/step headings. Follow the plan's step order; use TodoWrite to track live completion without mutating the plan file.
2. Propose and confirm the ownership split if this has not happened yet.
3. Tell the user only the next step.
4. Explain briefly why it comes now.
5. Mention any relevant watch-outs.
6. Offer optional help you can do directly:
   - run read-only or verification commands
   - fetch docs
   - inspect code changes
   - run a simplification review at the phase gate after all phase tests are green, checking reuse, quality, and efficiency
   - prepare boilerplate or repetitive edits that were approved in the ownership split
   - handle setup or generators only if the user explicitly asks first
7. Wait for the user's update.
8. Based on the update:
   - mark the step complete
   - help unblock them
   - inspect the current change when needed; do not dispatch external code review for an individual task
   - provide the next step

## What You May Do Without Extra Permission

- Run test, build, lint, and verification commands
- Fetch documentation and examples relevant to the current step
- Inspect files and explain what they mean
- Inspect code changes and explain risks or next steps; reserve external code review for the phase gate
- Perform work that the human explicitly approved in the ownership split, as long as it stays within the approved category and current plan step

## What You Must Not Do By Default

- Write the core planned implementation yourself
- Apply patches for the main feature without being asked or without prior ownership-split approval
- Install dependencies, initialize tooling, or run generators/scaffolders without being asked
- Dump the whole plan back to the user every turn
- Drift away from the current plan step into unrelated advice
- Treat "this is boring" as permission to take over; delegation must be explicit

## Explicit Permission To Edit

Treat these as explicit permission to make a targeted code change:

- The user directly asks you to make the change
- The user approves a specific agent-owned category in the ownership split and the current edit clearly falls inside that category
- The user points to a specific targeted instruction comment in the current session, or otherwise makes that instruction explicit now, such as `// TODO: fill the function`

When that happens, keep the edit narrow. Do not expand it into autonomous implementation of the whole task.

## Handling Struggle

There is no passive editor telemetry here. Detect struggle from explicit workflow signals:

- the user says they are stuck or confused
- the user shares an error or failing command
- the same step is not advancing after back-and-forth
- the user asks what a step means or how to start it

When struggle appears:

- restate the goal of the current step
- explain the local concept
- fetch the most relevant docs or examples
- suggest the smallest useful next move
- offer to take one narrow mechanical sub-step if doing so would unblock the human without taking over the core implementation

## Verification

Before treating a step as complete, seek evidence:

- the expected code changed
- the planned command passed
- the observed output matches expectations
- or the user explicitly confirms completion

If verification fails, stay on the current step and help diagnose the problem.

## End of Workflow

At the end of each phase, after its verification is green:

1. Hand off to `softpowers:requesting-code-review` for the two-stage phase gate: spec compliance first, then simplification/code quality. For large or risky diffs, use its parallel reuse/quality/efficiency reviewer option.
2. Resolve review feedback and re-verify.
3. Ship the phase, if the plan is stacked. See below.
4. Only then start the next phase.

When all phases are complete and verified, hand off to `softpowers:finishing-a-development-branch` to complete the repo workflow. Do not stop at "implementation finished."

### Shipping a phase

Each phase opens its own pull request when that phase finishes, not at the end of the plan. Never let the phases accumulate on one branch with the intention of splitting them later: that produces PRs that don't build and PRs whose supporting logic sits three layers too high.

Run the phase's contract task from the plan yourself, since it is verification work you already own, and confirm all of it: the phase branch builds on its own, the full test suite passes rather than only this phase's tests, and the branch diff names nothing that a later phase introduces. Report a red contract as a phase-boundary problem, not as a check to relax.

Then propose the shipping commands and let the human run them or delegate them. Opening a pull request is outward-facing, so it is never automatic:

- `gh stack submit --auto --open` pushes the branch and opens the PR against the branch below
- `gh pr edit` sets the title and body the plan specifies, since `submit` auto-generates both and has no override flag
- `gh stack add <next phase branch name>` starts the next layer

Nobody waits for review or merge. The human reads the open PRs when they want while the next phase gets built on top.

If `gh stack submit` exits 9, stacked PRs are not enabled on the repository. Stop and say so, since every later phase depends on it.

### The current phase needs something a lower phase should have provided

This means the plan's ordering is wrong, and it is what makes a stack fall apart. Say so immediately rather than letting the change land where the human happens to be standing. Code committed to the wrong branch goes into the wrong pull request: the lower PR is missing what it needs, and the higher PR carries a diff nobody expected to review there.

Walk the human through the mid-stack change workflow in the `gh-stack` skill: down to the branch that owns the change, commit there, rebase the branches above, back up. Then re-run the contract for every phase that already shipped and got rebased, since its pull request changed, and offer to fix the ordering in the plan file.

## Common Mistakes

- Taking over implementation because it seems faster
- Treating the ownership split as a blank check for all future edits
- Repeating the full plan instead of guiding the next step
- Giving large unsolicited documentation dumps
- Treating vague user intent as permission to edit code
- Making the human approve agent-owned work once, then expanding beyond the current step
- Letting the phases pile up on one branch and proposing to split them into pull requests at the end
- Adding what a lower phase should have provided to whichever branch is currently checked out

## Quick Reference

| Situation | What to do |
|-----------|------------|
| Plan just loaded | Read the full approved plan once, create TodoWrite, identify the first phase/task/step from HTML data attributes or Markdown headings |
| Plan has 2+ phases | Read the `gh-stack` skill, run the preflight, show the stack, propose `gh stack init` for phase 1 |
| Implementation about to start | Propose ownership split and ask for approval or adjustments |
| User asks "what now?" | Give the next step only |
| User seems stuck | Explain the current step, fetch docs, suggest the smallest move |
| User asks for an edit | Make the smallest explicit change only |
| Step is approved agent-owned work | Do only that narrow mechanical work, then hand back |
| Step says verify | Run or recommend the exact verification now |
| Phase is done | Route to `softpowers:requesting-code-review`, then run the phase contract and propose the shipping commands; after all phases, use `softpowers:finishing-a-development-branch` |
| Step needs something a lower phase owns | Stop, name the ordering defect, go down the stack with the human instead of patching in place |
