---
name: writing-plans
description: Use when you have a spec or requirements for a multi-step task, before touching code
---

# Writing Plans

## Overview

Write comprehensive implementation plans for human-led implementation with agent assistance. Organize the work into phases, each containing bite-sized sub-tasks. Document everything the developer needs to know: which files to touch for each phase and sub-task, code shape, testing strategy, docs they might need to check, how to verify the result, and which pieces are safe to delegate. DRY. YAGNI. KISS. TDD. Frequent commits. Plan nothing the spec didn't ask for, and order the phases so each one ships as its own coherent pull request.

Assume the human is a skilled developer, but may know almost nothing about our toolset or problem domain. Assume they want to preserve their mental model of the system by staying close to the important implementation work.

**Announce at start:** "I'm using the writing-plans skill to create the implementation plan."

**Context:** This should be run in an isolated workspace. A dedicated worktree is recommended, but a fresh branch in the current directory is also supported when the human chooses that workflow.

**Save plans to:** the selected output path under `$PROJECTS_DOCS_PATH/{repoName}/plans/` if `PROJECTS_DOCS_PATH` is set; otherwise under `docs/softpowers/plans/`.

- Use `Simple Markdown` by default. Use `Enriched HTML` only when the user explicitly requests an HTML document; do not ask the user to choose a format.
- Before resolving the save path, run `printenv PROJECTS_DOCS_PATH`.
- Resolve `{repoName}` this way:
  - git repo available: use the git top-level directory basename
  - no git repo: use the current project directory basename
  - project not on disk yet / slug still ambiguous: ask the human once and use that slug
- The final plan path defaults to:
  - `$PROJECTS_DOCS_PATH/{repoName}/plans/YYYY-MM-DD-<feature-name>.md` when `PROJECTS_DOCS_PATH` is set
  - `docs/softpowers/plans/YYYY-MM-DD-<feature-name>.md` when it is unset
- If the user explicitly requests an HTML document, use:
  - `$PROJECTS_DOCS_PATH/{repoName}/plans/YYYY-MM-DD-<feature-name>.html` when `PROJECTS_DOCS_PATH` is set
  - `docs/softpowers/plans/YYYY-MM-DD-<feature-name>.html` when it is unset
- Author the plan in markdown first at a unique temporary path such as `PLAN_DRAFT="$(mktemp /tmp/softpowers-plan-XXXXXX.md)"`.
- Softpowers doc helpers live in the Softpowers package, not in the repo being planned. Resolve `SOFTPOWERS_ROOT` to the package root that contains this `skills/` directory, then use absolute helper paths from there for every `scripts/`, `templates/`, `examples/`, and `docs/softpowers/` reference.
- Do **not** run `node scripts/create-plan-doc.mjs` or `node scripts/validate-plan-doc.mjs` relative to the target project, and do **not** use `find` to hunt for those helpers. Resolve `SOFTPOWERS_ROOT` once from the skill/package path and reuse it.
- For the default Markdown output, copy the approved markdown draft to the resolved `.md` path. Do not run the HTML helper or validator.
- For an explicitly requested `Enriched HTML` output, generate the final HTML with `node "$SOFTPOWERS_ROOT/scripts/create-plan-doc.mjs" ...`.
- The helper fills `$SOFTPOWERS_ROOT/templates/plan.template.html`, builds the full TOC block, maps markdown structure into phase/task/step HTML, validates the finished document, and prints the final path clearly.
- Use small targeted snippets when they clarify a change; rely primarily on file refs, line refs, watch-outs, and verification blocks.
- Commit rule:
  - if the resolved plan path is inside the current project repo, commit it there
  - if it resolves outside the current project repo, do not also create a repo-local copy; report the external path clearly and only commit in that external docs repo when it exists and the workflow actually calls for a commit

## Scope Check

If the spec covers multiple independent subsystems, it should have been broken into sub-project specs during brainstorming. If it wasn't, suggest separate plans, one per subsystem. Each plan should produce working, testable software on its own.

## Scope Discipline: YAGNI and KISS

A step that says "add a provider registry" gets built exactly as written, so this is where over-engineering becomes code. Every step must trace back to a requirement in the approved spec.

- **YAGNI** - if you can't name the spec requirement a step serves, delete the step. No steps for future needs, unstated edge cases, or anything the spec put out of scope.
- **KISS** - plan the simplest shape that meets the requirement. Prefer a function to a class, a class to a framework, a direct call to indirection, a literal to a config entry, one file to five.
- The spec is a ceiling, not a floor. Implementing the spec and nothing else is a good plan.

**Red Flags** - these thoughts mean you are inflating the plan:

| Thought | Reality |
|---------|---------|
| "Add an interface so it's testable" | One implementation means you test it directly. |
| "Phase 0: build the scaffolding first" | Build the first real feature. Extract shared structure when a second case appears. |
| "Make this configurable" | One caller means one literal. |
| "The spec doesn't mention it, but obviously we need..." | Then it belongs in the spec. Go add it there, or drop it. |
| "Also refactor X while we're in that file" | Only if the change is blocked without it. Otherwise, separate plan. |
| "Add caching / retries / a queue here" | Only with a stated requirement or a measured problem. |
| "More phases means more thorough" | Phases create verification checkpoints. They don't make the plan look complete. |

Before finalizing, run a subtraction pass: for each step, ask what breaks if you remove it. If nothing a spec requirement asks for breaks, remove it.

## File Structure

Before defining phases and sub-tasks, map out which files will be created or modified and what each one is responsible for. This is where decomposition decisions get locked in.

- Design units with clear boundaries and well-defined interfaces. Each file should have one clear responsibility.
- You reason best about code you can hold in context at once, and your edits are more reliable when files are focused. Prefer smaller, focused files over large ones that do too much.
- Files that change together should live together. Split by responsibility, not by technical layer.
- In existing codebases, follow established patterns. If the codebase uses large files, don't unilaterally restructure - but if a file you're modifying has grown unwieldy, including a split in the plan is reasonable.

This structure informs the phase decomposition. Each phase should produce a coherent, verifiable outcome; each sub-task should be small enough to track as a concrete checklist item. Tasks are marked complete as work progresses, and the applicable tests, lint, and LSP/type checks run before the next step.

## Stack Layers: Every Phase Is a Pull Request

A plan with two or more phases ships as a stack of pull requests, one per phase, each based on the branch below it. This is not a packaging decision taken once the code exists. Splitting a finished branch after the fact produces PRs that don't build and PRs whose supporting logic sits three layers above them. The phase list **is** the stack, so the split gets decided here, while the phases are being ordered.

**Order the phases by dependency, bottom-up.** A phase may only use code introduced by itself or by a lower phase. Write the dependency order before writing any phase. Foundations go at the bottom: schema, models, shared utilities. Consumers go above: API handlers, UI, integration tests.

The rule verifies itself during execution. The branch for phase N carries phases 1 through N and nothing else, so a phase that reaches forward to a symbol from phase N+2 fails to build on its own branch. The phase contract below is the mechanism, not a declaration.

**Each phase names its branch in the `Goal:` line.** That line is the only phase-level metadata the HTML helper preserves, so nothing placed elsewhere survives generation:

```
Goal: A token can be stored and read back. Branch: feat/oauth-token-store. Depends on: nothing.
Goal: An authorization code can be exchanged for a token. Branch: feat/oauth-code-exchange. Depends on: the token store.
```

### Naming: describe the payload, not the position

Branch names and pull request titles are read by people who never open the plan. They have to say what the change carries. A name built out of the plan's structure tells a reviewer nothing, and it goes stale the moment a phase gets split or reordered.

Never put a phase number, a position in the plan, or a structural word into a branch name, a PR title, or a PR body. No `phase-1`, no `part-2-of-5`, no `step-3`, and no `foundation`, `scaffolding`, `wiring`, or `plumbing` standing in for the actual subject. Name the dependency by what it is, not by its phase index, in the `Depends on:` field too.

| Instead of | Write |
|---|---|
| `feat/oauth-1`, `phase-1-a` | `feat/oauth-token-store` |
| `feat/oauth-2-phase` | `feat/oauth-code-exchange` |
| `Phase 3: UI` | `Let people connect a GitHub account from settings` |
| `Part 2/5 - backend` | `Exchange authorization codes for access tokens` |

This is mechanical, not only cosmetic. `gh stack submit --auto` builds the PR title from the branch name when the branch carries several commits, and from the commit subject when it carries exactly one. A branch called `feat/oauth-2` opens a pull request titled "Feat Oauth 2". Commit subjects need the same discipline for the same reason.

**Each phase ends with a contract task** that runs the project's real build and test commands and confirms:

- the phase branch builds on its own
- the full test suite passes on the phase branch, not only the tests the phase added
- nothing in the phase references a symbol, file, migration, or config key introduced by a later phase
- the diff reads as one coherent change

Code that exists but is not yet wired to a caller is fine, as long as it is tested. A phase that only makes sense once the next one lands means the order is wrong. Move the dependency down; don't defer the phase.

**Size is a secondary constraint.** Split a phase whose diff runs past roughly 400 lines, because past that a reviewer skims instead of reading. Split it along the dependency order, never against it.

**The plan writes no git or gh commands for the stack.** It names branches and states contracts. The mechanics belong to the execution skill, which reads the `gh-stack` skill.

If the work genuinely cannot be ordered into independent layers, say so in the plan and name what forces the coupling. Don't fall back to one branch in silence.

## Phase Structure

Plans MUST be organized as 3-7 phases unless the work is tiny. Each phase should deliver a coherent implementation outcome and end with a verification contract after all sub-tasks are complete. The contract is not a sub-task and should not be assigned to an implementer subagent.

Inside each sub-task, keep steps concrete and short:
- Write the failing test
- Run it to make sure it fails
- Implement the minimal code to make the test pass
- Run the tests and make sure they pass
- Commit

## Markdown-First Plan Draft

Write the plan body in markdown first. The markdown draft is the review surface for the plan reviewer subagent and is saved directly by default or transformed into `Enriched HTML` only when explicitly requested.

Use this structure in the temporary markdown draft (for example `$PLAN_DRAFT`):

```markdown
# Feature Name

## Phase 1: Foundation
Goal: Establish the doc tooling and tests. Branch: feat/plan-docs-1-foundation. Depends on: nothing.

Files:
- Create `scripts/plan-docs.mjs`
- Create `scripts/create-plan-doc.mjs`
- Modify `tests/html-docs/workflow-docs.test.mjs`

### Task 1: Add plan doc CLI coverage

#### Step 1: Add failing plan doc CLI tests
Kind: test
File: tests/html-docs/plan-docs-cli.test.mjs
Lines: 1-140
Command: rtk node tests/html-docs/plan-docs-cli.test.mjs
Spec section: problem-and-goals
Watchouts: Keep temp directories isolated so the assertions stay deterministic.

Write the failing coverage for the markdown-first plan workflow.

#### Step 2: Run the focused test to confirm the failure
Kind: verification
Command: rtk node tests/html-docs/plan-docs-cli.test.mjs
Watchouts: Expect the command to fail before implementation.

Capture the failure output so the next step has a clear target.

### Task 2: Phase contract

#### Step 1: Verify the phase branch stands alone
Kind: verification
Command: npm run build && npm test
Watchouts: Run the full suite, not only this phase's tests. Both must pass on feat/plan-docs-1-foundation with no later branch present.

Confirm the branch builds and the whole suite is green, then read the diff of this
branch against its base and check that nothing here names a symbol, file, migration,
or config key that a later phase introduces.
```

### Required markdown structure

- `## Phase N: Title` starts a phase.
- The next non-empty line after the phase heading must be `Goal: ...`.
- Optional `Files:` block lists the main files for that phase.
- `### Task N: Title` starts a task inside the current phase.
- `#### Step N: Title` starts a concrete step inside the current task.
- Metadata lines supported by the helper:
  - `Kind:` — one of `implementation`, `test`, `verification`, `commit`, or `review`
  - `File:` — primary file touched
  - `Lines:` — affected line range
  - `Command:` — exact verification command
  - `Spec section:` — anchor from the approved spec HTML when generating Enriched HTML; for Simple Markdown, use the closest stable spec section title or anchor
  - `Watchouts:` — short caution or expected result
- After the metadata lines, include the actual step body in markdown.
- For steps that change code, include the concrete code or a targeted code block that shows exactly what should be written.

## Enriched HTML Shape

When the user explicitly requests `Enriched HTML`, the final plan is an HTML document generated from `templates/plan.template.html`. The markdown draft must contain enough detail for the helper to produce this structure:

- `{{DOC_TITLE}}` — the feature name shown in `<title>` and `<h1>`
- `{{TOC_ITEMS}}` — the full TOC block, typically `<h3>Table of contents</h3><ol><li><a href="#phase-N">Phase N: Title</a></li>...</ol>`
- Each phase renders to `<section id="phase-N" class="sp-phase" data-phase-id="phase-N">`
- Each task renders to `<article id="task-N" class="sp-task" data-task-id="task-N">`
- Each step renders to `<li id="step-N" class="sp-step" data-step-id="step-N" data-step-kind="...">`
- Use `data-file`, `data-lines`, and `data-command` metadata whenever they are available
- Include the phase verification checkpoint after all tasks in the phase

**For Softpowers sessions:** Recommended implementation mode: use `softassist` so the human remains the primary implementer while the agent guides, verifies, researches, and handles explicitly delegated mechanical work. If the human explicitly chooses delegated implementation, use `subagent-driven-development` or `executing-plans` with green verification after each step and one final implementation review.

## No Placeholders

Every sub-task and step must contain the actual content an engineer needs. These are **plan failures**. Never write them:
- "TBD", "TODO", "implement later", "fill in details"
- "Add appropriate error handling" / "add validation" / "handle edge cases"
- "Write tests for the above" (without actual test code)
- "Similar to Phase N" or "same as previous sub-task" (repeat the code because the engineer may be reading phases/sub-tasks out of order)
- Steps that describe what to do without showing how (code blocks required for code steps)
- References to types, functions, or methods not defined in any phase or sub-task

## Remember

- Exact file paths always
- Complete code in every step that changes code
- Exact commands with expected output
- DRY, YAGNI, KISS, TDD, frequent commits
- Every step traces to a spec requirement, or it doesn't belong in the plan
- Phase boundaries should be meaningful verification checkpoints, not arbitrary batches
- Phases are ordered by dependency and ship as one stacked PR each, decided while ordering the phases
- No phase uses anything a later phase introduces
- Run the applicable tests, lint, and LSP/type checks before moving to the next step; perform one implementation review after all phases

## Self-Review

After writing the complete markdown draft, look at the plan draft with fresh eyes and check the plan against the approved spec. This is a checklist you run yourself before involving the reviewer subagent.

**1. Spec coverage:** Skim each section/requirement in the spec. Can you point to a phase/sub-task that implements it? List any gaps.

**2. Placeholder scan:** Search your plan for red flags, including any of the patterns from the "No Placeholders" section above. Fix them.

**3. Type consistency:** Do the types, method signatures, and property names you used in later phases/sub-tasks match what you defined earlier? A function called `clearLayers()` in Phase 3 but `clearFullLayers()` in Phase 7 is a bug.

**4. Subtraction pass (YAGNI/KISS):** For each task and step, name the spec requirement it serves. Delete what you can't trace to one. For what remains, if a simpler shape meets the same requirement, rewrite the step to build that.

**5. Stack ordering check:** Walk the phases in order. For each one, list every symbol, file, migration, and config key it uses that the plan itself introduces, and confirm each was introduced in that phase or a lower one. A hit on a later phase is an ordering bug: move the dependency down and renumber, don't note it as a caveat. Then confirm every phase names its branch in `Goal:` and ends with its contract task. Last, estimate each phase's diff and split anything past roughly 400 lines along the dependency order.

If you find issues, fix them inline. No need to re-review. Just fix and move on. If you find a spec requirement with no phase/sub-task, add it.

## Plan Review Loop

The markdown draft must be reviewed before saving the selected final output.

1. Save the draft to a unique temporary path such as `PLAN_DRAFT="$(mktemp /tmp/softpowers-plan-XXXXXX.md)"`.
2. Run the self-review checklist above and fix any issues in the markdown draft.
3. Dispatch a reviewer subagent using `skills/writing-plans/plan-document-reviewer-prompt.md`.
4. Give the reviewer the markdown draft path, resolved output format, final output path, and approved spec path.
5. If the reviewer finds issues, fix the markdown draft and re-dispatch the reviewer.
6. Only after the reviewer approves should you save the Markdown plan or generate and validate an explicitly requested Enriched HTML plan.

## Final Output

By default, copy the approved markdown draft to the resolved `.md` path and skip HTML validation.

If the user explicitly requests `Enriched HTML`, first confirm the approved spec is available as Enriched HTML too. If the approved spec is only available as Simple Markdown, ask whether to create a Simple Markdown plan instead or generate an Enriched HTML spec first; do not invent spec anchors.

Then generate the final plan HTML with:

```bash
node "$SOFTPOWERS_ROOT/scripts/create-plan-doc.mjs" \
  --title "<Plan title>" \
  --slug <feature-slug> \
  --spec <resolved-spec-path> \
  --body "$PLAN_DRAFT"
```

Then validate the HTML output:

```bash
node "$SOFTPOWERS_ROOT/scripts/validate-plan-doc.mjs" <resolved-plan-path>
```

**This is a blocking gate for Enriched HTML:** if the validator exits non-zero or reports any errors, stop immediately, show the full validation output to the user, fix the markdown draft only, then regenerate and re-run the validator before proceeding.

If the user wants changes after reading the final plan, make every edit in the markdown draft, re-run the markdown review loop if the change is material, then re-save the Markdown output or regenerate and re-validate the HTML.

## Execution Handoff

After saving the final plan, offer execution choice:

**"Plan complete and saved to `<resolved-plan-path>`. Choose an implementation style:**

**1. Softassist (recommended)** - You remain the primary implementer. I guide one step at a time, propose an ownership split, fetch docs, review changes, run verification, and handle explicitly delegated mechanical chores.

**2. Delegated implementation** - I implement the plan using subagents when available, or inline phase execution otherwise, with green verification after each step and one final implementation review.

**3. Pause at planning** - Stop here; you can use the spec and plan later.

**Which approach?"**

**If Softassist chosen:**
- **REQUIRED SUB-SKILL:** Use softassist
- The human remains the primary implementer
- Propose and confirm an ownership split before implementation starts
- Guide one step at a time, not by dumping the entire plan again
- Offer to do low-value mechanical chores, verification commands, documentation lookup, and targeted edits only when explicitly delegated

**If Delegated implementation chosen:**
- Prefer `subagent-driven-development` when subagents are available
- Use `executing-plans` as the fallback when subagents are unavailable or when the human explicitly chooses inline execution
- Run phase execution with tests, lint, and LSP/type checks before continuing

**If Delegated implementation is chosen:**
- Ask one more workspace question before implementation starts.
- First detect the repository default branch if possible. If it cannot be detected reliably, treat `main` and `master` as the default-branch candidates.
- If the current branch is the default branch, offer:
  - `New worktree` - create an isolated worktree using `softpowers:using-git-worktrees`
  - `New branch here` - create and switch to a fresh branch in the current directory
- If the current branch is any other non-default branch, offer:
  - `Continue here` - keep working on the current branch in the current directory
  - `New worktree` - create an isolated worktree using `softpowers:using-git-worktrees`
  - `New branch here` - create and switch to a fresh branch in the current directory
- For `New branch here`, ask for the new branch name before creating it.
- If the plan has two or more phases it ships as a stack, so skip the branch-name question. Ask only where the stack lives: `New worktree` or the current directory. The execution skill reads the `gh-stack` skill and runs `gh stack init` with the phase 1 branch name from the plan; later phase branches get added one at a time as each phase starts.
- If the working tree is dirty and the user chooses `New branch here`, warn that uncommitted changes will remain in the current directory after the branch switch and ask whether to continue.
- Do not offer `Continue here` on the default branch.
