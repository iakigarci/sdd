---
name: implement-parallel
description: "Ship 2 or 3 approved tickets at once: one background agent per ticket, each in its own worktree, each ending in a PR."
disable-model-invocation: true
---

Run `/implement` on two or three tickets at the same time, as [`docs/workflow.md` → Parallel tickets](../../../docs/workflow.md#parallel-tickets) allows. The arguments are the issue numbers. This session gates the tickets, starts one agent per ticket, relays what they report and ends with a merge order. The agents implement; nobody here merges.

## 1. Gate

- **Count**: two or three tickets. With one, tell the user to run `/implement #<n>`. With more than three, say the workflow runs at most three at once and ask which to start now.
- **Approval**: read each ticket (`gh issue view <n> --json labels,title,body`). A ticket without the `ready-for-agent` label is refused in `/implement`'s words: "Ticket #<n> has no `ready-for-agent` label, so a person has not approved it for implementation. Add the label after reading it, then rerun `/implement`." Go on with the rest only while at least two remain.
- **Separate areas**: name the area of the code each ticket changes, from its "What to build" and "Blocked by" sections. Two tickets that change the same module, or one blocked by another in the set, can't run together: say which, and stop. A shared list file that each ticket appends a line to (such as `.agents/skills/VENDORED.md`) is fine; step 4 finds those conflicts.

The gate is done when every remaining ticket is approved, there are two or three of them, and you have named each one's area.

## 2. Launch

Run `git fetch origin`, then start every agent in one message so they run concurrently: one background agent per ticket, with `isolation: "worktree"` so each gets its own checkout. Each gets this brief with `<n>` filled in, and nothing from this conversation, so its work rests on the ticket alone:

> Implement GitHub issue #`<n>` in this repository. `/implement` is user-invoked, so read `.agents/skills/implement/SKILL.md` and follow it yourself, from step 0 to its end: a PR with green CI. Branch from `origin/main`. Its review step runs `/code-review` and, for a sensitive diff, `/security-review`, both through the Skill tool; if either can't run here, say so in the PR's Merge Danger and in your report. Where `/implement` would stop for the user (a seam that crosses a public API or persistence boundary, an escalation to Opus), stop and report the question. One or two sibling tickets run in parallel in other worktrees, so change only what your ticket needs and leave lines you aren't changing as they are. Never merge. Report the PR URL, the CI state, the evidence table, the review-findings line, and anything you could not run.

## 3. Relay

As each agent reports, give the user one line for its ticket: the PR URL and CI state, or the question it stopped on. Pass the user's answer back to that agent with `SendMessage`; it resumes with its context and carries on.

## 4. Merge order

Once every agent has a PR with green CI, merge the branches onto `main` in a throwaway worktree to see how they combine, then remove it:

```bash
git fetch origin
git worktree add --detach <tmp> origin/main
# in <tmp>, for each PR branch:
git merge --no-edit origin/<branch> || { git diff --name-only --diff-filter=U; git merge --abort; }
git worktree remove --force <tmp>
```

Report the merge order, clean branches first, with the files each conflict touches. The PRs are merged one at a time and every branch after the first merges `main` before its PR is ready (workflow.md): when the user says a PR has landed, offer to merge `main` into the next branch, resolve the conflict, rerun `just check` and push.

After the last merge, the agents' worktrees under `.claude/worktrees/` and their local branches can go: `git worktree remove <path>` and `git branch -D <branch>`, once `git status` in each worktree shows nothing uncommitted.
