#!/usr/bin/env bash
# Checks the spec reviewer agent's frontmatter (.claude/agents/), that it is
# the only reviewer agent, that /code-review carries the Standards brief for
# the calling session, and that its independence check names the spec
# reviewer's model.
#   .agents/skills/code-review/scripts/reviewer-agents_test.sh
set -uo pipefail

root=$(git -C "$(dirname "$0")" rev-parse --show-toplevel)
skill="$root/.agents/skills/code-review/SKILL.md"
fail=0

# frontmatter <file>: the lines between the first two `---`.
frontmatter() { awk '/^---$/ {n++; next} n == 1' "$1"; }

has() {
  local file=$1 pattern=$2
  frontmatter "$root/$file" | grep -qE -- "$pattern" ||
    { echo "✗ $file: frontmatter lacks /$pattern/"; fail=1; }
}

# spec-reviewer is the one named reviewer agent; Standards runs in session.
reviewers=$(cd "$root/.claude/agents" 2>/dev/null && ls -- *-reviewer.md 2>/dev/null)
[[ $reviewers == spec-reviewer.md ]] ||
  { echo "✗ .claude/agents/ reviewer agents are '${reviewers//$'\n'/ }', want only spec-reviewer.md"; fail=1; }

for agent in spec-reviewer; do
  f=.claude/agents/$agent.md
  [[ -f $root/$f ]] || { echo "✗ $f missing"; fail=1; continue; }
  has "$f" "^name: $agent$"
  has "$f" '^tools: Read, Grep, Glob, Bash$'
  has "$f" '^disallowedTools: .*\bAgent\b'
  has "$f" '^disallowedTools: .*\bSkill\b'
  has "$f" '^disallowedTools: .*\bEdit\b'
  has "$f" '^disallowedTools: .*\bWrite\b'
  has "$f" 'matcher: "Bash"'
  has "$f" 'command: .*/\.claude/hooks/review-bash-guard\.sh'
done

has .claude/agents/spec-reviewer.md '^model: opus$'
has .claude/agents/spec-reviewer.md '^omitClaudeMd: true$'

# The independence check compares against the spec reviewer's model.
model=$(frontmatter "$root/.claude/agents/spec-reviewer.md" | sed -n 's/^model: //p')
grep -qF "check-independence.sh <fixed-point> $model\`" "$skill" ||
  { echo "✗ SKILL.md independence check does not use the spec reviewer's model ($model)"; fail=1; }

# The spec reviewer is launched by name with only the fixed point and spec.
grep -qF 'Launch `spec-reviewer` by name, in the background, with exactly: `Fixed point: <fixed-point>. Spec: <reference from step 2>.`' "$skill" ||
  { echo "✗ SKILL.md does not launch spec-reviewer by name with the one-line prompt"; fail=1; }
grep -qF 'spawns one generic sub-agent instead, given the body of `.claude/agents/spec-reviewer.md`' "$skill" ||
  { echo "✗ SKILL.md lacks the generic sub-agent fallback for the Spec axis"; fail=1; }

# The Standards brief lives in the skill and runs in the calling session.
skill_has() {
  grep -qF -- "$1" "$skill" || { echo "✗ SKILL.md lacks: $1"; fail=1; }
}
skill_has '### 5. Review the Standards axis yourself'
skill_has '## Standards brief'
skill_has '### Smell baseline'
skill_has 'Tag each finding High / Medium / Low with its `file:line`.'
skill_has 'End with a Security line: findings on input validation, injection, secrets or personal data in logs, or unsafe concurrency, or "none seen in this diff".'
for smell in 'Mysterious Name' 'Duplicated Code' 'Feature Envy' 'Data Clumps' 'Primitive Obsession' \
  'Repeated Switches' 'Shotgun Surgery' 'Divergent Change' 'Speculative Generality' \
  'Message Chains' 'Middle Man' 'Refused Bequest'; do
  skill_has "- **$smell**:"
done
skill_has 'under `## Standards` (yours) and `## Spec`'

# No reference to the removed standards-reviewer agent survives.
if stale=$(git -C "$root" grep -l 'standards-reviewer' -- ':!*reviewer-agents_test.sh'); then
  echo "✗ references to the removed standards-reviewer agent: $stale"; fail=1
fi

((fail)) && exit 1
echo "reviewer-agents: all checks pass"
