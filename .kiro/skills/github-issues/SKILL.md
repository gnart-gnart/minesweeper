---
name: github-issues
description: Create, label, link, and close GitHub Issues for this public repository. Use when filing a bug or feature request, triaging, referencing issues in commits or branches, or planning work.
---

# GitHub Issues

Issues are the source of truth for planned work. The repo is public, so write issues for strangers: no secrets, private URLs, or personal data.

## When to file
- Every bug, feature, and non-trivial task gets an issue before work starts.
- Search existing issues first to avoid duplicates: `gh issue list --search "<keywords>"`.
- Trivial fixes (typos) may skip the issue.

## Title
Short, specific, plain language. Optionally prefix with the commit type: `feat: add flag mode toggle`, `fix: first tap can hit a mine`.

## Body templates

Bug:
```
**What happened**
**Expected**
**Steps to reproduce**
1.
**Environment** (device, OS version, app version)
**Screenshots/logs**
```

Feature:
```
**Problem / motivation**
**Proposed solution**
**Acceptance criteria**
- [ ]
```

## Labels
Use a small, consistent set: `bug`, `feature`, `docs`, `chore`, `question`, `good first issue`, `help wanted`, `blocked`, `in progress`. Add priority labels (`priority: high`, `priority: low`) only when needed. Each issue gets exactly one type label.

## Linking work to issues
- Branch: `type/<issue-number>-description`.
- Commits: `Refs #N` in the footer, `Closes #N` on the final commit.
- PR: `Closes #N` in the description so GitHub closes the issue on merge.
- Large work: break into small issues and track with a checklist in a parent issue.

## Statuses
GitHub only has built-in states, so the flow below uses them plus labels:
- Issue: `Open` or `Closed`. Closed has a reason: `completed` or `not planned` (duplicate or won't-fix).
- Pull request: `Draft`, `Open` (ready for review), `Merged`, or `Closed` (unmerged).
- If the repo uses a GitHub Project board, its default statuses are `Todo`, `In Progress`, `Done`. Keep the card in sync with the steps below. Merging a PR that closes an issue normally moves the card to `Done` automatically.

## Lifecycle (every issue must reach a final state)
1. **Create**: clear title, body from a template, one type label. State: Open (Todo).
2. **Start**: assign yourself, create the branch `type/<N>-description`, and open a draft PR early with `Closes #N`. Add the `in progress` label (or move the card to In Progress) if the project uses one. Comment if scope changes.
3. **Review**: mark the PR ready for review once tests pass and the description is complete.
4. **Merge**: squash-merge the PR. The `Closes #N` line closes the issue as `completed` and the card moves to Done.
5. **Verify**: after the merge, run `gh issue view <N>` and confirm it is Closed. If it is still open (missing or malformed `Closes #N`, or merged into a non-default branch), close it manually with a comment linking the PR.
6. **Clean up**: remove `in progress` or `blocked` labels, and delete the branch.

An issue is never left Open once its work is merged. An issue that will not be done is closed as `not planned` with a comment explaining why. Close duplicates with a link to the original.

If work stalls, comment with the current state and add the `blocked` label so the status is accurate.

## Agent behavior
Creating, editing, commenting on, or closing issues is visible publicly. Do it only when the user asks. Draft the title and body for approval first when the request is open-ended.
