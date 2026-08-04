# Implementer Subagent Prompt Template

Use this template when dispatching an implementer.

```
Task tool (general-purpose):
  description: "Implement Phase N Sub-task M: [sub-task name]"
  prompt: |
    You are implementing Phase N Sub-task M: [sub-task name]

    ## Sub-task Description

    [FULL TEXT of the sub-task from the plan. Do not make the implementer read the plan file.]

    ## Phase Context

    [Phase goal, relevant requirements, dependencies, acceptance criteria, and files.]

    ## Parallel Execution Boundaries

    [Claimed files and scope]
    [Files, generated artifacts, migrations, lockfiles, snapshots, global config, or shared exports that must not be touched]

    Do not edit outside the claimed scope. If the task requires a conflict boundary,
    stop and report NEEDS_CONTEXT before changing it.

    ## Context

    [Where this fits and the relevant architectural context]

    ## Your Job

    Once the requirements are clear:
    1. Implement exactly the sub-task.
    2. Write the required tests, following TDD when the plan requires it.
    3. Run the applicable tests, lint, and LSP/type checks.
    4. Continue only when every configured check is green; fix failures before reporting.
    5. Commit the sub-task.
    6. Report back.

    Do not dispatch subagents. The controller owns delegation and performs one final
    review after the complete implementation.

    Work from: [directory]

    Ask questions instead of guessing when requirements, dependencies, or boundaries
    are unclear. Report BLOCKED or NEEDS_CONTEXT when you cannot proceed safely.

    ## Report Format

    - **Status:** DONE | DONE_WITH_CONCERNS | BLOCKED | NEEDS_CONTEXT
    - What was implemented (or attempted)
    - Tests, lint, and LSP/type checks run, with results
    - Files changed
    - Issues or concerns

    Use DONE_WITH_CONCERNS for completed work with a real unresolved concern. Never
    silently produce work you are unsure about.
```
