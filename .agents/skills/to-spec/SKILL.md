---
name: to-spec
description: "Turn the current conversation into a spec published to the project issue tracker, with no interview: just a synthesis of what was discussed."
disable-model-invocation: true
model: inherit
---

This skill takes the current conversation context and codebase understanding and produces a spec. Don't interview the user: synthesize what you already know.

The issue tracker should have been provided to you. If not, tell the user to write `docs/agents/issue-tracker.md` first.

## Process

1. Explore the repo to understand the current state of the codebase, if you haven't already. Use the project's domain glossary vocabulary throughout the spec, and respect any ADRs in the area you're touching.

2. Sketch out the seams at which you're going to test the feature. Existing seams should be preferred to new ones. Use the highest seam possible. If new seams are needed, propose them at the highest point you can. The fewer seams across the codebase, the better - the ideal number is one.

Show the user the seam sketch and ask once whether it matches their expectations. This is one confirmation of the sketch, not an interview: the build tests at these seams without asking again, so they get their one check here.

3. Write the spec using the template below, then publish it to the project issue tracker. Do not apply `ready-for-agent`: the user adds it after reading (`docs/workflow.md`, Human checkpoint).

<spec-template>

## Problem Statement

The problem that the user is facing, from the user's perspective.

## Solution

The solution to the problem, from the user's perspective.

## User Stories

A numbered list of user stories. Each user story should be in the format of:

1. As an <actor>, I want a <feature>, so that <benefit>

<user-story-example>
1. As a mobile bank customer, I want to see balance on my accounts, so that I can make better informed decisions about my spending
</user-story-example>

Cover every behaviour the feature has from the user's side, one story each; the tickets and the spec review are checked against this list.

## Implementation Decisions

A list of implementation decisions that were made. This can include:

- The modules that will be built/modified
- The interfaces of those modules that will be modified
- Technical clarifications from the developer
- Architectural decisions
- Schema changes
- API contracts
- Specific interactions

Leave out specific file paths and code snippets: they go stale quickly.

Exception: if a prototype produced a snippet that encodes a decision more precisely than prose can (state machine, reducer, schema, type shape), inline it within the relevant decision and note briefly that it came from a prototype. Trim to the decision-rich parts, not a working demo, just the important bits.

## Threat Model

A short security pass over the feature, one line per item.

- **Trust boundaries**: where data or control crosses into more-trusted code (user input, network, other services, files, environment).
- **Assets**: what an attacker wants (credentials, personal data, money, availability).
- **STRIDE**: one line each for Spoofing, Tampering, Repudiation, Information disclosure, Denial of service, Elevation of privilege: the threat and its mitigation, or `n/a`.

## Testing Decisions

A list of testing decisions that were made. Include:

- A description of what makes a good test (only test external behavior, not implementation details)
- Which modules will be tested
- Prior art for the tests (i.e. similar types of tests in the codebase)

## Out of Scope

A description of the things that are out of scope for this spec.

## Further Notes

Any further notes about the feature.

</spec-template>

This skill pins its model in frontmatter; see `docs/agents/models.md`.
