---
name: using-softpowers
description: Use when starting any conversation or when task scope changes and you need to decide between direct execution, light guidance, and the full Softpowers workflow
---

<SUBAGENT-STOP>
If you were dispatched to execute a specific task, skip this bootstrap.
</SUBAGENT-STOP>

<EXTREMELY-IMPORTANT>
Softpowers is optional. You do NOT need to force the full Softpowers workflow onto every task.

Use lightweight skills for focused domain, tool, or reference work. Use heavy workflow skills only when the human asks, the task clearly warrants them, or the human chooses the structured flow.
</EXTREMELY-IMPORTANT>

## Choose a mode

- **Direct execution** — tiny, clear, one-step work or an explicit “just do it.”
- **Light guidance** — a short plan or a few trade-offs are useful, but formal documents are not.
- **Full Softpowers flow** — a new feature, risky refactor, ambiguous behavior change, or an explicit request to brainstorm, plan, or work systematically.

For gray-area tasks, ask one short workflow-choice question:

> “I can handle this directly, keep it lightweight with a short plan in chat, or use the full Softpowers flow. Which do you want?”

Do not re-ask after a mode is chosen unless scope changes or the human changes direction. Explicit skill requests bypass this question.

## Implementation rule

Work through the next step when the applicable **tests, lint, and LSP/type checks** are green. If a project does not configure one of those checks, skip it; do not invent a command.

Do not dispatch external implementation reviewers after individual tasks or at phase boundaries. After all implementation work and final verification are complete, run **one final review** of the whole change before completion. Separate spec and plan document review loops remain unchanged.

## Loading skills

Invoke relevant skills before acting, but do not confuse “relevant” with maximum ceremony. Use the narrowest applicable skill outside the full flow. In the full flow, use process skills first, then implementation skills.

Use the platform’s native skill loader:

- Claude Code: `Skill`
- Copilot CLI: `skill`
- Gemini CLI: `activate_skill`
- Other platforms: follow their skill-loading documentation

Skills use Claude Code tool names. For non-Claude platforms, use the mappings in `references/copilot-tools.md` and `references/codex-tools.md`; Gemini loads its mapping through `GEMINI.md`.

User and repository instructions control the requested workflow. Do not turn a direct request into a formal ceremony merely because a heavier skill exists.
