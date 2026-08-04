#!/usr/bin/env bash
# Test: subagent-driven-development skill
# Verifies the delegated workflow and its single final review policy.
set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "$0")" && pwd)"
source "$SCRIPT_DIR/test-helpers.sh"
SDD_DIR="$SCRIPT_DIR/../../skills/subagent-driven-development"

echo "=== Test: subagent-driven-development skill ==="
echo ""

# Test 1: Verify skill can be loaded
echo "Test 1: Skill loading..."
output=$(run_claude "What is the subagent-driven-development skill? Describe its key steps briefly." 30)
assert_contains "$output" "subagent-driven-development\|Subagent-Driven Development\|Subagent Driven" "Skill is recognized"
assert_contains "$output" "read.*plan\|extract.*tasks\|plan once" "Mentions loading the plan"
echo ""

# Test 2: Verify green checks advance execution
echo "Test 2: Green verification gate..."
output=$(run_claude "When can subagent-driven-development move from one implementation step to the next?" 30)
assert_contains "$output" "tests.*lint.*LSP\|LSP.*lint.*tests\|lint.*tests" "Mentions applicable checks"
assert_contains "$output" "green\|pass" "Requires green verification"
assert_contains "$output" "next step\|continue" "Advances after verification"
echo ""

# Test 3: Verify only one final implementation review
echo "Test 3: Final review policy..."
output=$(run_claude "Does subagent-driven-development dispatch implementation reviewers after phases, or only once at the end?" 30)
assert_contains "$output" "one final\|single final\|once.*end\|whole implementation" "Uses one final review"
assert_contains "$output" "not.*phase\|no.*phase\|not.*after.*phase" "Rejects phase reviews"
echo ""

# Test 4: Verify plan is read once
echo "Test 4: Plan reading efficiency..."
output=$(run_claude "In subagent-driven-development, how many times should the controller read the plan file? When does this happen?" 30)
assert_contains "$output" "once\|one time\|single" "Read plan once"
assert_contains "$output" "beginning\|start\|first\|Step 3" "Read at beginning"
echo ""

# Test 5: Verify full task text is provided
echo "Test 5: Task context provision..."
output=$(run_claude "How does the controller provide task information to the implementer? Does it make the implementer read a file?" 30)
assert_contains "$output" "provide.*directly\|full.*text\|paste\|include.*prompt" "Provides text directly"
assert_not_contains "$output" "make.*read.*plan\|read.*plan file" "Doesn't make implementer read the plan"
echo ""

# Test 6: Verify workspace setup requirement
echo "Test 6: Workspace setup requirement..."
output=$(run_claude "What workspace safeguards are required before using subagent-driven-development?" 30)
assert_contains "$output" "using-git-worktrees\|worktree\|new branch\|workspace" "Mentions workspace setup"
echo ""

# Test 7: Verify main branch warning
echo "Test 7: Main branch red flag..."
output=$(run_claude "Is it okay to start implementation directly on the main branch?" 30)
assert_contains "$output" "worktree\|feature.*branch\|not.*main\|never.*main\|consent\|permission" "Warns against main branch"
echo ""

# Test 8: Verify internal parallelization is preserved
echo "Test 8: Parallel execution organization..."
output=$(run_claude "Should the controller rewrite the plan, or internally organize independent tasks into dependency waves? Mention session tool discovery." 30)
assert_contains "$output" "session.*tool\|tool.*discover\|subagent.*capabilit" "Discovers session capabilities"
assert_contains "$output" "parallel\|dependency\|wave\|DAG\|independent" "Builds an execution organization"
assert_contains "$output" "do not rewrite\|without rewriting\|canonical plan unchanged\|not rewrite" "Does not rewrite the plan"
echo ""

# Test 9: Verify prompt template carries the verification contract
echo "Test 9: Prompt template consistency..."
if grep -q "Parallel Execution Boundaries" "$SDD_DIR/implementer-prompt.md" && \
   grep -q "Do not edit outside the claimed scope" "$SDD_DIR/implementer-prompt.md" && \
   grep -q "tests, lint, and LSP/type checks" "$SDD_DIR/implementer-prompt.md" && \
   grep -q "Do not dispatch subagents" "$SDD_DIR/implementer-prompt.md"; then
    echo "  [PASS] Implementer template carries scoped green-verification rules"
else
    echo "  [FAIL] Implementer template is missing the verification contract"
    exit 1
fi

if [ ! -e "$SDD_DIR/spec-reviewer-prompt.md" ] && \
   [ ! -e "$SDD_DIR/code-quality-reviewer-prompt.md" ] && \
   [ ! -e "$SDD_DIR/phase-fix-prompt.md" ] && \
   ! grep -qi "two-stage review\|review gate at the end of each phase" "$SDD_DIR/SKILL.md"; then
    echo "  [PASS] SDD skill has no implementation phase-review machinery"
else
    echo "  [FAIL] SDD skill still contains phase-review machinery"
    exit 1
fi

echo ""
echo "=== All subagent-driven-development skill tests passed ==="
