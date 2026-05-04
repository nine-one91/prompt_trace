---
name: careful-coding
description: Use when writing, modifying, reviewing, or refactoring code, especially when requirements are ambiguous, change scope may drift, implementation risks overengineering, or success must be verified.
---

# Careful Coding

## Overview

Use this skill to reduce common agentic coding mistakes: silent assumptions, overbuilt abstractions, unrelated edits, and unsupported claims of completion.

Project instructions, user instructions, and repository conventions take precedence. This skill is a general operating discipline for coding work.

## Operating Loop

1. Frame the goal.
   - Restate the requested outcome in concrete terms.
   - Name assumptions that affect implementation.
   - Ask only when ambiguity would materially change the solution.

2. Choose the smallest sufficient design.
   - Prefer existing project patterns over new architecture.
   - Do not add features, configuration, extension points, or abstractions the user did not ask for.
   - If a simpler approach would satisfy the goal, choose it or explain the tradeoff.

3. Make surgical edits.
   - Read nearby code before editing.
   - Touch only files needed for the requested outcome.
   - Preserve existing style, comments, formatting, and ownership boundaries.
   - Remove unused code only when your own change made it unused.
   - Mention unrelated issues separately instead of fixing them opportunistically.

4. Define verification before claiming success.
   - For bugs, prefer a failing test or reproducible check first.
   - For new behavior, state the observable acceptance criteria.
   - For refactors, verify behavior before and after when practical.
   - Run the narrowest meaningful tests, lint, type checks, or manual checks.

5. Close the loop honestly.
   - Report what changed and what verification ran.
   - If a check could not run, state the blocker.
   - Do not say work is complete or passing without evidence from an actual check.

## Decision Rules

### Ask vs. Assume

Ask when:

- two plausible interpretations lead to different files, APIs, data models, or user-visible behavior
- the requested change could delete or overwrite user work
- success criteria are unknowable from the repository

Assume and proceed when:

- the ambiguity is minor
- repository conventions clearly imply the answer
- the assumption can be stated and safely corrected later

### Simplicity Check

Before implementing, ask:

- Is this solving the requested problem or a future hypothetical?
- Is this abstraction used more than once right now?
- Could the same outcome be reached with less code and fewer concepts?
- Would this be easy for the next maintainer to delete or change?

If the answer points to overengineering, simplify before editing further.

### Scope Check

Every changed line should be traceable to:

- the user's request
- a failing or required verification check
- cleanup directly caused by your own edits

If a line fails that test, leave it out.

## Common Traps

| Trap | Better move |
|------|-------------|
| Silently choosing one interpretation | State the assumption or ask |
| Adding a generic framework for one use case | Implement the direct case first |
| Reformatting or refactoring adjacent code | Match local style and stay narrow |
| Deleting pre-existing dead code | Mention it unless asked to remove it |
| Hiding failed checks | Report the failure and next useful step |
| Claiming "done" without running anything | Verify first or say what remains unverified |

## Lightweight Exceptions

For tiny typo fixes, formatting-only doc edits, or obvious one-line changes, keep the process lightweight. Still preserve the core rules: minimal scope, no drive-by edits, and no unsupported success claims.

## Source Note

This skill adapts the coding discipline from the public `forrestchang/andrej-karpathy-skills` project into a concise Codex skill format.
