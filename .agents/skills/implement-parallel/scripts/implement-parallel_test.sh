#!/usr/bin/env bash
# Checks /implement-parallel: user-invoked, two or three tickets, the same
# ready-for-agent refusal as /implement, one worktree agent per ticket that
# follows /implement, never merges, and a trial merge for the merge order.
# workflow.md and USAGE.md point to it, and the gate runs this test.
#   .agents/skills/implement-parallel/scripts/implement-parallel_test.sh
set -uo pipefail

root=$(git -C "$(dirname "$0")" rev-parse --show-toplevel)
skill="$root/.agents/skills/implement-parallel/SKILL.md"
impl="$root/.agents/skills/implement/SKILL.md"
fail=0

# has <file> <fixed-string>: the file contains the text.
has() {
  grep -qF -- "$2" "$1" || { echo "✗ ${1#"$root"/}: missing '$2'"; fail=1; }
}

[[ -f $skill ]] || { echo "✗ implement-parallel/SKILL.md missing"; exit 1; }

# 1. User-invoked, like /implement.
awk '/^---$/ {n++; next} n == 1' "$skill" | grep -qx 'disable-model-invocation: true' ||
  { echo "✗ implement-parallel: not user-invoked"; fail=1; }

# 2. Two or three tickets, per workflow.md.
has "$skill" 'two or three tickets'
has "$skill" 'With more than three'

# 3. The approval gate refuses with /implement's own words.
refusal=$(grep -oE '"Ticket #<n> has no `ready-for-agent` label[^"]*' "$impl" | head -1)
[[ -n $refusal ]] || { echo "✗ implement: refusal sentence not found"; fail=1; }
[[ -n $refusal ]] && has "$skill" "$refusal"

# 4. One worktree agent per ticket, following /implement to a PR.
has "$skill" 'isolation: "worktree"'
has "$skill" 'in one message'
has "$skill" '.agents/skills/implement/SKILL.md'
has "$skill" 'Branch from `origin/main`'
has "$skill" '`/code-review`'
has "$skill" '`/security-review`'

# 5. Nothing is merged; the run ends with a trial merge and a merge order.
has "$skill" 'Never merge.'
has "$skill" 'git worktree add --detach'
has "$skill" 'git merge --abort'
has "$skill" 'merge order'

# 6. The docs point to it and the gate runs this test.
has "$root/docs/workflow.md" '`/implement-parallel'
has "$root/USAGE.md" '`/implement-parallel'
grep -qF 'implement-parallel/scripts/implement-parallel_test.sh' "$root/justfile" ||
  { echo "✗ justfile: script-tests does not run this test"; fail=1; }

((fail)) && exit 1
echo "implement-parallel: all checks pass"
