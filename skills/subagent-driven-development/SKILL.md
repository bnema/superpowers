---
name: subagent-driven-development
description: Use when executing phased implementation plans with sub-tasks in the current session
---

# Subagent-Driven Development

Execute phased plans by dispatching fresh subagents for sub-tasks, with a two-stage review gate at the end of each phase: spec compliance first, then simplification/code quality.

This is Softpowers' delegated implementation mode. Use it only when the human explicitly chooses to have agents implement the plan. For the default human-led path, use `softassist` instead.

**Why subagents:** You delegate tasks to specialized agents with isolated context. By precisely crafting their instructions and context, you ensure they stay focused and succeed at their task. They should never inherit your session's context or history. You construct exactly what they need. This also preserves your own context for coordination work.

**Core principle:** Fresh subagent per sub-task + an internal parallel execution schedule + one two-stage review gate per phase (spec then simplification/quality) = high quality without review spam. Track task completion as work progresses, but dispatch external reviewers only after the whole phase is complete.

## When to Use

```dot
digraph when_to_use {
    "Have implementation plan?" [shape=diamond];
    "Tasks mostly independent?" [shape=diamond];
    "Stay in this session?" [shape=diamond];
    "subagent-driven-development" [shape=box];
    "executing-plans" [shape=box];
    "Manual execution or brainstorm first" [shape=box];

    "Have implementation plan?" -> "Tasks mostly independent?" [label="yes"];
    "Have implementation plan?" -> "Manual execution or brainstorm first" [label="no"];
    "Tasks mostly independent?" -> "Stay in this session?" [label="yes"];
    "Tasks mostly independent?" -> "Manual execution or brainstorm first" [label="no - tightly coupled"];
    "Stay in this session?" -> "subagent-driven-development" [label="yes - subagent dispatch available"];
    "Stay in this session?" -> "executing-plans" [label="no - inline fallback or explicitly chosen"];
}
```

**vs. Executing Plans (inline fallback):**
- Same session (no context switch)
- Fresh subagent per sub-task (no context pollution)
- Explicit discovery of available session tools and multi-subagent capabilities before dispatch
- Internal parallelization pass: derive dependency waves from the plan without rewriting the plan
- One two-stage review at the end of each phase: spec compliance first, then simplification/code quality
- No reviewer dispatch after individual sub-tasks
- Faster iteration with fewer reviewer invocations than per-task review

## The Process

```dot
digraph process {
    rankdir=TB;

    "Establish workspace mode" [shape=box style=filled fillcolor=lightyellow];
    "Discover session tools and subagent capabilities" [shape=box style=filled fillcolor=lightyellow];
    "Read plan once; extract phases, tasks, files, dependencies, verification" [shape=box];
    "Build internal execution DAG and parallel waves (do not rewrite plan)" [shape=box];
    "Ready wave exists?" [shape=diamond];
    "Dispatch independent implementer subagents in parallel (./implementer-prompt.md)" [shape=box];
    "Any implementer asks questions or blocks?" [shape=diamond];
    "Answer, split, serialize, or re-dispatch with more context/model" [shape=box];
    "Implementers test, commit, self-review, report" [shape=box];
    "Mark completed tasks and unblock dependent work" [shape=box];
    "Phase complete?" [shape=diamond];
    "Run phase verification" [shape=box];
    "Dispatch spec reviewer for completed phase (./spec-reviewer-prompt.md)" [shape=box];
    "Spec reviewer approves?" [shape=diamond];
    "Dispatch fix subagent for spec gaps" [shape=box];
    "Dispatch simplification/code-quality reviewer for completed phase (./code-quality-reviewer-prompt.md)" [shape=box];
    "Quality reviewer approves?" [shape=diamond];
    "Dispatch fix subagent for quality issues" [shape=box];
    "Run phase contract, submit stacked PR, add next phase branch" [shape=box style=filled fillcolor=lightyellow];
    "Mark phase complete" [shape=box];
    "Dispatch final code reviewer subagent for entire implementation" [shape=box];
    "Use softpowers:finishing-a-development-branch" [shape=box style=filled fillcolor=lightgreen];

    "Establish workspace mode" -> "Discover session tools and subagent capabilities";
    "Discover session tools and subagent capabilities" -> "Read plan once; extract phases, tasks, files, dependencies, verification";
    "Read plan once; extract phases, tasks, files, dependencies, verification" -> "Build internal execution DAG and parallel waves (do not rewrite plan)";
    "Build internal execution DAG and parallel waves (do not rewrite plan)" -> "Ready wave exists?";
    "Ready wave exists?" -> "Dispatch independent implementer subagents in parallel (./implementer-prompt.md)" [label="yes"];
    "Dispatch independent implementer subagents in parallel (./implementer-prompt.md)" -> "Any implementer asks questions or blocks?";
    "Any implementer asks questions or blocks?" -> "Answer, split, serialize, or re-dispatch with more context/model" [label="yes"];
    "Answer, split, serialize, or re-dispatch with more context/model" -> "Ready wave exists?";
    "Any implementer asks questions or blocks?" -> "Implementers test, commit, self-review, report" [label="no"];
    "Implementers test, commit, self-review, report" -> "Mark completed tasks and unblock dependent work";
    "Mark completed tasks and unblock dependent work" -> "Phase complete?";
    "Phase complete?" -> "Run phase verification" [label="yes"];
    "Phase complete?" -> "Ready wave exists?" [label="no"];
    "Run phase verification" -> "Dispatch spec reviewer for completed phase (./spec-reviewer-prompt.md)";
    "Dispatch spec reviewer for completed phase (./spec-reviewer-prompt.md)" -> "Spec reviewer approves?";
    "Spec reviewer approves?" -> "Dispatch fix subagent for spec gaps" [label="no"];
    "Dispatch fix subagent for spec gaps" -> "Run phase verification" [label="re-review"];
    "Spec reviewer approves?" -> "Dispatch simplification/code-quality reviewer for completed phase (./code-quality-reviewer-prompt.md)" [label="yes"];
    "Dispatch simplification/code-quality reviewer for completed phase (./code-quality-reviewer-prompt.md)" -> "Quality reviewer approves?";
    "Quality reviewer approves?" -> "Dispatch fix subagent for quality issues" [label="no"];
    "Dispatch fix subagent for quality issues" -> "Run phase verification" [label="re-review"];
    "Quality reviewer approves?" -> "Run phase contract, submit stacked PR, add next phase branch" [label="yes"];
    "Run phase contract, submit stacked PR, add next phase branch" -> "Mark phase complete";
    "Mark phase complete" -> "Ready wave exists?";
    "Ready wave exists?" -> "Dispatch final code reviewer subagent for entire implementation" [label="no"];
    "Dispatch final code reviewer subagent for entire implementation" -> "Use softpowers:finishing-a-development-branch";
}
```

### Workspace Setup

A plan with two or more phases ships as a stack of pull requests, one per phase, and the plan already names the branch for each phase in its `Goal:` line. Use the stacked path for those plans and the single-branch path only for a one-phase plan.

**Stacked plan.** Before dispatching any implementer subagent:

1. **REQUIRED SUB-SKILL:** read the `gh-stack` skill. It owns the command surface, the non-interactive flags, and the exit codes. Do not guess them and do not restate them here.
2. Preflight: `gh auth status`, `gh extension list` and confirm `github/gh-stack` is present, `git config rerere.enabled true`, and `git config remote.pushDefault origin` when several remotes exist. If the extension is missing, stop and give the human `gh extension install github/gh-stack`. Do not fall back to a single branch: the plan's phase boundaries assume a stack, and building everything on one branch to split it afterwards is the failure this workflow exists to prevent.
3. Ask where the stack lives: `New worktree` (use `softpowers:using-git-worktrees`) or the current directory. There is no branch-name question; the plan names the branches.
4. `gh stack init <phase 1 branch name from the plan>`, rooted on the repository default branch unless the human wants another base.
5. Do not create the later phase branches. Each gets added when its phase starts.

**Single-phase plan:**

1. Determine the repository default branch if possible. If it cannot be detected reliably, treat `main` and `master` as the default-branch candidates.
2. Determine the current branch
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

### Capability Discovery

Before reading and scheduling the plan, inspect what this session can actually do:

1. Identify available subagent/session tools and their concurrency model. Prefer explicit multi-agent tooling when it exists; otherwise fall back to one-at-a-time dispatch.
2. Identify whether the tool supports parallel children, dependency-aware workflows, background execution, result pickup, cancellation, and per-child working directories.
3. Identify available agent profiles or model choices, if the harness exposes them.
4. Note practical limits: max useful parallelism, whether agents share a working tree, whether they can commit independently, and how merge conflicts will be surfaced.
5. Use these capabilities to choose an execution organization. Do not assume Claude Code `Task` semantics in other harnesses.

If true parallel subagents are unavailable, keep the same dependency analysis but execute each ready item serially.

### Internal Parallelization Pass

After reading the plan once, rethink how to execute it. This is an internal controller schedule, not a plan rewrite.

1. Extract every phase, task, step, file path, command, acceptance criterion, and stated dependency.
2. Build a dependency graph:
   - Order tasks that depend on generated types, APIs, migrations, fixtures, or earlier behavior.
   - Treat tasks that edit the same file, adjacent files with shared exports, shared snapshots, lockfiles, migrations, generated files, or global config as conflicting unless the plan explicitly isolates them.
   - Treat verification, integration tests, commits, and reviews as barriers at phase boundaries.
3. Group ready work into parallel waves within the current phase. Never mix tasks from different plan phases into one wave. A phase review must cover the whole phase, and each phase is a separate branch in a strictly linear stack: two phases in flight at once puts commits on the wrong branch and therefore in the wrong pull request.
4. Define each original plan phase as the review boundary. Review only after every task in that phase and its verification are complete.
5. Keep the canonical plan unchanged. Track the internal schedule separately in your todo list or controller notes.
6. Before dispatch, give each implementer only its own task text plus the relevant phase context, dependencies, claimed files, and conflict boundaries.
7. If a task looks too broad for one agent, split it internally into smaller dispatch units only when the split preserves the plan's acceptance criteria. Do not edit the plan just to reflect the split.
8. When parallel agents finish, integrate reports deliberately before unblocking the next phase. Run the phase verification commands before review.

## Shipping Each Phase

A stacked plan opens one pull request per phase, at the end of that phase, before the next phase starts. Nothing is deferred to the end of the plan. A controller that lets every phase land on one branch and splits it afterwards produces PRs that don't build and PRs whose supporting logic sits three layers too high.

Once both phase reviewers approve:

1. Run the phase's contract task from the plan yourself, not through a subagent, and confirm all of it:
   - the phase branch builds on its own
   - the full test suite passes, not only the tests this phase added
   - reading the branch diff, nothing here names a symbol, file, migration, or config key that a later phase introduces
   Do not ship on a red contract. A failure here means the phase boundary is wrong, not that the check is too strict.
2. `gh stack submit --auto --open` to push the branch and open its pull request. `submit` sets the base to the branch below and links the stack on GitHub.
3. `gh pr edit` to set the title and body the plan specifies. `submit` auto-generates both and has no flag to override them.
4. `gh stack add <next phase branch name from the plan>`, then start dispatching the next phase's first wave.

Do not wait for review or merge. The human reviews the open PRs asynchronously while later phases get built on top.

If `gh stack submit` exits 9, stacked PRs are not enabled on the repository. Stop and tell the human, since every later phase depends on this working.

### An implementer needs something from a lower phase

This is the plan's phase ordering being wrong, and it is what makes a stack fall apart. **Never let the implementer patch around it at the current layer.** Code committed to the wrong branch lands in the wrong pull request: the lower PR is missing what it needs, and the higher PR carries a diff nobody expected to review there.

Treat it as a BLOCKED report. Do not re-dispatch with more context. Instead, as controller: follow the mid-stack change workflow in the `gh-stack` skill to navigate down to the branch that owns the change, land it there, rebase the branches above, and return. Then re-run the contract for every phase that already shipped and got rebased, because its pull request changed. Finally, tell the human the plan has an ordering defect, name which dependency belongs in which phase, and fix the plan file so the same inversion doesn't return on the next run.

## Model Selection

Use the least powerful model that can handle each role to conserve cost and increase speed.

**Mechanical sub-tasks** (isolated functions, clear specs, 1-2 files): use a fast, cheap model. Most sub-tasks are mechanical when the plan is well-specified.

**Integration and judgment tasks** (multi-file coordination, pattern matching, debugging): use a standard model.

**Architecture, design, and review tasks**: use the most capable available model.

**Sub-task complexity signals:**
- Touches 1-2 files with a complete spec → cheap model
- Touches multiple files with integration concerns → standard model
- Requires design judgment or broad codebase understanding → most capable model

## Handling Implementer Status

Implementer subagents report one of four statuses. Handle each appropriately:

**DONE:** Mark the sub-task complete. Integrate the report and update the internal dependency graph. Do not dispatch an external reviewer for this sub-task. When every task in the phase is complete, run the phase verification and begin the phase review gate.

**DONE_WITH_CONCERNS:** The implementer completed the sub-task but flagged doubts. Read the concerns before proceeding. If the concerns are about correctness or scope, address them before unblocking dependent work. If they're observations (e.g., "this file is getting large"), carry them into the phase review.

**NEEDS_CONTEXT:** The implementer needs information that wasn't provided. Provide the missing context and re-dispatch.

**BLOCKED:** The implementer cannot complete the sub-task. Assess the blocker:
1. If it's a context problem, provide more context and re-dispatch with the same model
2. If the sub-task requires more reasoning, re-dispatch with a more capable model
3. If the sub-task is too large, break it into smaller pieces
4. If the plan itself is wrong, escalate to the human

**Never** ignore an escalation or force the same model to retry without changes. If the implementer said it's stuck, something needs to change.

## Parallel Dispatch Discipline

Parallelism is for independent work only.

- Dispatch all ready, non-conflicting tasks in a wave together when the harness supports it.
- Assign each parallel child a clear file/scope claim and tell it not to edit outside that scope without asking.
- Do not run two implementers against the same files or shared generated artifacts at the same time.
- Do not start downstream work until the prerequisite wave has reported, verification has run, and the dependency graph has been updated.
- If parallel results conflict, stop the wave, resolve or dispatch a focused fix agent, then re-run verification before continuing.
- Use dependency-aware workflow tooling when available; otherwise manually launch independent children and wait for their terminal results before scheduling dependent work.
- Never run waves from two different phases at the same time, however independent they look. A stack is strictly linear, so work from a later phase committed while an earlier phase branch is checked out lands in the wrong pull request.

## Prompt Templates

- `./implementer-prompt.md` - Dispatch implementer subagent
- `./spec-reviewer-prompt.md` - Dispatch spec compliance reviewer subagent
- `./code-quality-reviewer-prompt.md` - Dispatch simplification/code-quality reviewer subagent
- `./phase-fix-prompt.md` - Dispatch fix subagent for phase review findings

## Example Workflow

`<resolved-plan-path>` means the actual plan location after resolving `$PROJECTS_DOCS_PATH`, if configured.

```
You: I'm using Subagent-Driven Development to execute this plan.

[Discover session tools: parallel children, workflow support, agent profiles, cwd support]
[Read plan file once: <resolved-plan-path>]
[Extract all phases and sub-tasks with full text and context]
[Build internal dependency graph and parallel waves without rewriting the plan]
[Create TodoWrite with phases, waves, and sub-tasks]

Phase A: Hook installation primitives

Wave A1: independent setup tasks

Sub-task 1.1: Hook installation script
Sub-task 2.1: Config directory discovery

[Get each sub-task text and phase context (already extracted)]
[Dispatch both implementation subagents in parallel with full sub-task text + context + claimed files]

Implementer: "Before I begin - should the hook be installed at user or system level?"

You: "User level (~/.config/softpowers/hooks/)"

[Controller continues collecting questions from parallel subagents as they arrive; only tasks whose questions are resolved proceed.]

Implementer: "Got it. Implementing now..."
[Later] Implementer:
  - Implemented install-hook command
  - Added tests, 5/5 passing
  - Self-review: Found I missed --force flag, added it
  - Committed

[Mark Sub-task 1.1 complete]
[Mark Sub-task 2.1 complete]
[Update dependency graph]

Wave A2: recovery modes (depends on A1)

Sub-task 1.2: Recovery modes

[Get Sub-task 1.2 text and phase context (already extracted)]
[Dispatch implementation subagent with full sub-task text + context]

Implementer: [No questions, proceeds]
Implementer:
  - Added verify/repair modes
  - 8/8 tests passing
  - Self-review: All good
  - Committed

[Mark Sub-task 1.2 complete]

[Phase A complete: run phase verification, then dispatch spec compliance reviewer for all Phase A changes]
Spec reviewer: ❌ Issues:
  - Missing: Progress reporting (spec says "report every 100 items")
  - Extra: Added --json flag (not requested)

[Dispatch fix subagent with ./phase-fix-prompt.md, Phase A requirements + spec review findings]
Fix subagent: Removed --json flag, added progress reporting

[Spec reviewer reviews Phase A again]
Spec reviewer: ✅ Phase spec compliant now

[Get git SHAs for the full phase, dispatch simplification/code-quality reviewer]
Code reviewer: Strengths: Solid. Issues (Important): Magic number (100)

[Dispatch fix subagent with ./phase-fix-prompt.md, Phase A requirements + quality review findings]
Fix subagent: Extracted PROGRESS_INTERVAL constant

[Code reviewer reviews Phase A again]
Code reviewer: ✅ Approved

[Run Phase A contract: build green on feat/hooks-1-primitives alone, full suite green,
 branch diff names nothing from a later phase]
[gh stack submit --auto --open -> PR #12 opened, base main]
[gh pr edit 12 with the title and body from the plan]
[gh stack add feat/hooks-2-recovery]

[Mark Phase A complete]

Phase B: [next phase]
...

[After all phases]
[Dispatch final code-reviewer]
Final reviewer: All requirements met, ready to merge

Done!
```

## Advantages

**vs. Manual execution:**
- Subagents follow TDD naturally
- Fresh context per sub-task (no confusion)
- Parallel-safe (subagents don't interfere)
- Subagent can ask questions (before AND during work)

**vs. Executing Plans:**
- Same session (no handoff)
- Continuous progress (no waiting)
- Phase review checkpoints are automatic

**Efficiency gains:**
- No file reading overhead (controller provides full text)
- Controller curates exactly what context is needed
- Subagent gets complete information upfront
- Questions surfaced before work begins (not after)

**Quality gates:**
- Self-review catches issues before handoff
- Two-stage review: spec compliance, then simplification/code quality
- Review loops ensure fixes actually work
- Spec compliance prevents over/under-building
- Code quality ensures implementation is well-built

**Cost:**
- More implementer invocations (one per sub-task)
- Fewer reviewer invocations than per-task review (2 reviewers per phase, plus final review)
- Controller does more prep work (extracting phases and sub-tasks upfront)
- Review loops add iterations, but only at phase boundaries
- Still catches issues before they cascade across phases

## Red Flags

**Never:**
- Start implementation on main/master branch without explicit user consent
- Skip reviews (spec compliance OR simplification/code quality)
- Proceed with unfixed issues
- Make subagent read plan file (provide full text instead)
- Skip scene-setting context (subagent needs to understand where task fits)
- Ignore subagent questions (answer before letting them proceed)
- Accept "close enough" on spec compliance (spec reviewer found issues = not done)
- Skip review loops (reviewer found issues = phase fix subagent fixes = review again)
- Let implementer self-review replace actual review (both are needed)
- **Start simplification/code-quality review before spec compliance is ✅** (wrong order)
- Dispatch spec or simplification/code-quality reviewers after every task/sub-task
- **Let phases pile up on one branch and split them into pull requests afterwards** (every phase ships when it finishes)
- Open a phase's pull request on a red contract, or run waves from two phases at once
- Let an implementer add what a lower phase should have provided to the branch it happens to be on

**If subagent asks questions:**
- Answer clearly and completely
- Provide additional context if needed
- Don't rush them into implementation

**If a phase reviewer finds issues:**
- Dispatch a fix subagent with `./phase-fix-prompt.md`, the phase requirements, relevant sub-task context, and reviewer findings
- Reviewer reviews the full phase again
- Repeat until approved
- Don't skip the re-review

**If subagent fails a sub-task:**
- Dispatch fix subagent with specific instructions
- Don't try to fix manually (context pollution)

## Integration

**Required workflow skills:**
- **gh-stack** - REQUIRED for any plan with two or more phases; owns every stack command this skill refers to
- **softpowers:using-git-worktrees** - REQUIRED only when the chosen workspace mode is `New worktree`
- **softpowers:writing-plans** - Creates the plan this skill executes
- **softpowers:requesting-code-review** - Code review template for reviewer subagents
- **softpowers:finishing-a-development-branch** - Complete development after all phase gates

**Subagents should use:**
- **softpowers:test-driven-development** - Subagents follow TDD for each implementation sub-task

**Fallback workflow:**
- **softpowers:executing-plans** - Use when subagent dispatch is unavailable or the human explicitly chooses inline execution
