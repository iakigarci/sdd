---
name: code-review
description: "Review the changes since a fixed point along two axes, Standards (the repo's coding standards) and Spec (the originating issue): Standards in this session, Spec in an independent named agent. Use when the user wants to review a branch, a PR, work-in-progress changes, or asks to \"review since X\"."
---

Two-axis review of the diff between `HEAD` and a fixed point the user supplies:

- **Standards**: does the code conform to this repo's documented coding standards? You review it yourself, in this session, with the brief below.
- **Spec**: does the code faithfully implement the originating issue / spec? The `spec-reviewer` agent (`.claude/agents/spec-reviewer.md`) reviews it: Opus, read-only, no project instructions. It sees only the fixed point and the spec reference, and fetches the spec and diff itself, so the review is independent of the session that wrote the code.

`spec-reviewer` is read-only and has neither the Agent nor the Skill tool. Never invoke `/code-review` from inside this skill or the agent.

The issue tracker should have been provided to you. If `docs/agents/issue-tracker.md` is missing, tell the user to write it first.

## Process

### 1. Pin the fixed point

Whatever the user said is the fixed point (a commit SHA, branch name, tag, `main`, `HEAD~5`, etc.). If they didn't specify one, ask for it.

Confirm it resolves (`git rev-parse <fixed-point>`) and that `git diff <fixed-point>...HEAD` (three-dot, against the merge-base) is non-empty. A bad ref or empty diff should fail here, not inside the review.

### 2. Identify the spec reference

Find a reference, not the contents; the Spec agent fetches the spec itself. In this order:

1. Issue references in the commit messages or branch name (`#123`, `Closes #45`, `feat/42-…`).
2. A path the user passed as an argument.
3. A spec file under `docs/` or `specs/` matching the branch name or feature.
4. If nothing is found, ask the user where the spec is. If they say there isn't one, skip the Spec agent and report "no spec available".

### 3. Check independence

Run `scripts/check-independence.sh <fixed-point> opus` from this skill's directory. It reads the `Co-Authored-By` trailers on the branch commits and prints one line: `Spec review independent`, `Spec review not independent` (the implementer is the spec reviewer's model, `opus`) or `Implementer model unknown`. Put that line at the top of the report.

### 4. Launch the Spec agent

Launch `spec-reviewer` by name, in the background, with exactly: `Fixed point: <fixed-point>. Spec: <reference from step 2>.`

The Spec prompt carries nothing else: no transcript, no `ASSUMP-#` list, no PR description, no summary of the change or of what you think it does. Anything more re-couples the review to the session that wrote the code.

An agent without named-agent support (e.g. Codex) spawns one generic sub-agent instead, given the body of `.claude/agents/spec-reviewer.md` followed by the same one-line prompt.

### 5. Review the Standards axis yourself

While the Spec agent runs, do the Standards pass in this session. The standards sources are anything in the repo that documents how code should be written: `docs/CODING_STANDARDS.md`, the language files under `docs/standards/`, `CONTRIBUTING.md`, and ADRs in `docs/adr/` that touch the changed area. Read them, then the change: `git log <fixed-point>..HEAD --oneline` and `git diff <fixed-point>...HEAD`. Read the surrounding code as needed. Review the diff as it stands, not what you meant it to do; whether it matches its spec is the Spec agent's job.

Apply the [Standards brief](#standards-brief) until every changed hunk has been checked against every standards file and every baseline smell.

### 6. Aggregate

Start with the independence line from step 3. Then present the two reports under `## Standards` (yours) and `## Spec` (the agent's, verbatim or lightly cleaned) headings. Keep the findings separate and in each axis's own order, because the two axes are deliberately separate (see _Why two axes_).

End with a one-line summary: total findings per axis, and the worst issue _within each axis_ (if any). Name one worst issue per axis, never a single winner across axes: that's the reranking the separation exists to prevent.

## Standards brief

Report, per file/hunk where relevant:

- (a) every place the diff violates a documented standard: cite the standard (file + the rule);
- (b) any baseline smell you spot (below): name it and quote the hunk.

Distinguish hard violations from judgement calls: documented-standard breaches can be hard, but baseline smells are always judgement calls, and a documented repo standard overrides the baseline. Skip anything tooling enforces. Tag each finding High / Medium / Low with its `file:line`.

End with a Security line: findings on input validation, injection, secrets or personal data in logs, or unsafe concurrency, or "none seen in this diff".

Report findings only, no preamble.

### Smell baseline

A fixed set of Fowler code smells (_Refactoring_, ch.3) that applies even when a repo documents nothing. Two rules bind it:

- **The repo overrides.** A documented repo standard always wins; where it endorses something the baseline would flag, suppress the smell.
- **Always a judgement call.** Each smell is a labelled heuristic ("possible Feature Envy"), never a hard violation. Like any standard here, skip anything tooling already enforces.

Each smell reads *what it is* → *how to fix*; match it against the diff:

- **Mysterious Name**: a function, variable, or type whose name doesn't reveal what it does or holds. → rename it; if no honest name comes, the design's murky.
- **Duplicated Code**: the same logic shape appears in more than one hunk or file in the change. → extract the shared shape, call it from both.
- **Feature Envy**: a method that reaches into another object's data more than its own. → move the method onto the data it envies.
- **Data Clumps**: the same few fields or params keep travelling together (a type wanting to be born). → bundle them into one type, pass that.
- **Primitive Obsession**: a primitive or string standing in for a domain concept that deserves its own type. → give the concept its own small type.
- **Repeated Switches**: the same `switch`/`if`-cascade on the same type recurs across the change. → replace with polymorphism, or one map both sites share.
- **Shotgun Surgery**: one logical change forces scattered edits across many files in the diff. → gather what changes together into one module.
- **Divergent Change**: one file or module is edited for several unrelated reasons. → split so each module changes for one reason.
- **Speculative Generality**: abstraction, parameters, or hooks added for needs the spec doesn't have. → delete it; inline back until a real need shows.
- **Message Chains**: long `a.b().c().d()` navigation the caller shouldn't depend on. → hide the walk behind one method on the first object.
- **Middle Man**: a class or function that mostly just delegates onward. → cut it, call the real target direct.
- **Refused Bequest**: a subclass or implementer that ignores or overrides most of what it inherits. → drop the inheritance, use composition.

## Why two axes

A change can pass one axis and fail the other:

- Code that follows every standard but implements the wrong thing → **Standards pass, Spec fail.**
- Code that does exactly what the issue asked but breaks the project's conventions → **Spec pass, Standards fail.**

Reporting them separately stops one axis from masking the other.
