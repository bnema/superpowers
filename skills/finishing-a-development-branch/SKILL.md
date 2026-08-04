---
name: finishing-a-development-branch
description: Use when implementation is complete, all tests pass, and you need to decide how to integrate the work - guides completion of development work by presenting structured options for merge, PR, or cleanup
---

# Finishing a Development Branch

## Overview

Guide completion of development work by presenting clear options and handling chosen workflow.

**Core principle:** Verify tests → Detect whether this is a single branch or a stack → Run local finalization hook if present → Present options → Execute choice → Clean up.

**Announce at start:** "I'm using the finishing-a-development-branch skill to complete this work."

## The Process

### Step 1: Verify Tests

**Before presenting options, verify tests pass:**

```bash
# Run project's test suite
npm test / cargo test / pytest / go test ./...
```

**If tests fail:**
```
Tests failing (<N> failures). Must fix before completing:

[Show failures]

Cannot proceed with merge/PR until tests pass.
```

Stop. Don't proceed to Step 2.

**If tests pass:** Continue to Step 2.

### Step 2: Determine Base Branch, or Detect a Stack

First check whether this work is a stack of pull requests rather than a single branch:

```bash
gh stack view --json
```

Exit code 2 means there is no stack; continue with the single-branch flow below. Any successful output means the work shipped one pull request per phase, each already open. Read the `gh-stack` skill before running anything else, then go to Step 4b.

For a single branch, determine the base:

```bash
# Try common base branches
git merge-base HEAD main 2>/dev/null || git merge-base HEAD master 2>/dev/null
```

Or ask: "This branch split from main - is that correct?"

### Step 3: Run Local Finalization Hook

Before presenting options, check whether the active agent/project/user environment defines a local ready-for-PR or finalization hook.

If present, run it first. It may require clean-tree checks, extra reviews, release checks, documentation updates, PR preparation, or external tooling. When it completes, continue here and present the normal options.

If no local hook exists, continue directly.

### Step 4a: Present Options (single branch)

Present exactly these 4 options:

```
Implementation complete. What would you like to do?

1. Keep branch for local inspection
2. Merge back to <base-branch> locally
3. Push and create a Pull Request
4. Discard this work

Which option?
```

**Don't add explanation** - keep options concise.

### Step 4b: Present Options (stack)

Every phase already has an open pull request, so there is nothing left to push and nothing to merge locally. Three of the single-branch options do not apply here, and `gh pr merge` does not work on a stacked pull request at all.

Show the stack first, one line per branch with its PR number and state, taken from `gh stack view --json`. Flag any branch where `needsRebase` is true and offer `gh stack sync` before anything else.

Then present exactly these 3 options:

```
Implementation complete. <N> pull requests open. What would you like to do?

1. Leave the stack open for review
2. Merge the whole stack
3. Discard this work

Which option?
```

**Option 1: Leave the stack open.** Print the PR URLs and stop. Say that after any of them merges, `gh stack sync --prune` brings the rest back in line.

**Option 2: Merge the whole stack.** Use `gh stack merge` as documented in the `gh-stack` skill. The merge is all-or-nothing across the stack, so report which pull request blocked it if it fails rather than merging them one by one. Follow with `gh stack sync --prune`. Ask the human which merge method they want before running it; the command reuses the last method otherwise.

**Option 3: Discard.** Same typed confirmation as the single-branch flow, listing every branch and every pull request that would be closed.

### Step 5: Execute Choice

#### Option 1: Keep branch for local inspection

```bash
# Keep the branch checked out for manual inspection
echo "Branch <name> preserved at <path>."
```

**Don't cleanup worktree.**

#### Option 2: Merge Locally

```bash
# Switch to base branch
git checkout <base-branch>

# Pull latest
git pull

# Merge feature branch
git merge <feature-branch>

# Verify tests on merged result
<test command>

# If tests pass
git branch -d <feature-branch>
```

Then: Cleanup worktree (Step 6)

#### Option 3: Push and Create PR

```bash
# Push branch
git push -u origin <feature-branch>

# Create PR
gh pr create --title "<title>" --body "$(cat <<'EOF'
## Summary
<2-3 bullets of what changed>

## Test Plan
- [ ] <verification steps>
EOF
)"
```

Then: Keep worktree (Step 6)

#### Option 4: Discard This Work

**Confirm first:**
```
This will permanently delete:
- Branch <name>
- All commits: <commit-list>
- Worktree at <path>

Type 'discard' to confirm.
```

Wait for exact confirmation.

If confirmed:
```bash
git checkout <base-branch>
git branch -D <feature-branch>
```

Then: Cleanup worktree (Step 6)

### Step 6: Cleanup Worktree

**For Options 2 and 4:**

Check if in worktree:
```bash
git worktree list | grep $(git branch --show-current)
```

If yes:
```bash
git worktree remove <worktree-path>
```

**For Options 1 and 3:** Keep worktree.

## Quick Reference

| Option | Merge | Push | Keep Worktree | Cleanup Branch |
|--------|-------|------|---------------|----------------|
| 1. Keep for inspection | - | - | ✓ | - |
| 2. Merge locally | ✓ | - | - | ✓ |
| 3. Create PR | - | ✓ | ✓ | - |
| 4. Discard | - | - | - | ✓ (force) |

## Common Mistakes

**Skipping test verification**
- **Problem:** Merge broken code, create failing PR
- **Fix:** Always verify tests before offering options

**Open-ended questions**
- **Problem:** "What should I do next?" → ambiguous
- **Fix:** Present exactly 4 structured options

**Skipping local finalization hooks**
- **Problem:** User/project expects extra ready-for-PR checks before options
- **Fix:** Check for a local finalization hook before presenting options

**Automatic worktree cleanup**
- **Problem:** Remove worktree when might need it (Options 1, 3)
- **Fix:** Only cleanup for Options 2 and 4

**No confirmation for discard**
- **Problem:** Accidentally delete work
- **Fix:** Require typed "discard" confirmation

## Red Flags

**Never:**
- Proceed with failing tests
- Present final options before an applicable local finalization hook runs
- Merge without verifying tests on result
- Delete work without confirmation
- Force-push without explicit request
- Run `gh pr merge` on a stacked pull request
- Offer the single-branch options once `gh stack view --json` reports a stack

**Always:**
- Verify tests before offering options
- Check for a stack before presenting anything
- Present exactly 4 options for a single branch, 3 for a stack
- Get typed confirmation before discarding
- Clean up worktree for Options 2 & 4 only

## Integration

**Called by:**
- **subagent-driven-development** - After final implementation review and verification
- **executing-plans** (Step 4) - After all phases complete
- **softassist** - After all phases are complete and verified

**Pairs with:**
- **gh-stack** - Owns every stack command referred to in Step 4b
- **using-git-worktrees** - Cleans up worktree created by that skill
