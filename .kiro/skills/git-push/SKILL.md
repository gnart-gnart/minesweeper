---
name: git-push
description: Push branches to GitHub and open pull requests for this project. Use when pushing commits, publishing a branch, opening or merging a pull request, or checking pre-push safety.
---

# Pushing and pull requests

The repo is public. Anything pushed is visible to everyone and effectively permanent, including secrets in history.

## Pre-push checklist
1. `git branch --show-current` confirms you are NOT on `main`.
2. `git remote -v` confirms the remote is `gnart-gnart/minesweeper`.
3. `git status` is clean, and `git log origin/main..HEAD --oneline` shows only the commits you intend to publish.
4. Every commit message has a type prefix.
5. No secrets, keystores, `.env`, tokens, or personal data in the diff: `git diff origin/main..HEAD`.
6. Tests and build pass (once the project has them).

## Pushing
- First push of a branch: `git push -u origin <branch-name>`.
- Later pushes: `git push`.
- If rejected because the remote has new commits, run `git pull --rebase` (private branch) or `git pull` (shared branch), resolve conflicts, rerun tests, and push again.
- Force push is never used on `main`. On your own feature branch, only when needed after a rebase and only with `git push --force-with-lease`.
- If a secret was pushed, treat it as compromised: rotate it first, then clean history.

## Pull requests
- Open a PR from the feature branch into `main`. Prefer `gh pr create` when the GitHub CLI is available.
- Title follows the commit format: `type: short description`.
- Body contains:
  - What changed and why.
  - How it was tested (devices/emulators for mobile changes).
  - Screenshots or recordings for UI changes.
  - `Closes #<issue>` so the issue closes on merge.
- Keep PRs small and focused on one issue. Mark unfinished work as a draft.
- Merge by squash by default, so `main` gets one typed commit per PR. The squash commit title must keep the `type:` prefix.

## PR lifecycle (every PR must reach Merged or Closed)
1. **Draft**: open early as a draft (`gh pr create --draft`) while work is in progress.
2. **Ready**: when tests pass and the description is complete, run `gh pr ready`.
3. **Checks**: wait for CI (if any) and review feedback. Address comments with new commits.
4. **Merge**: `gh pr merge --squash --delete-branch`. The squash title must keep the `type:` prefix.
5. **Verify**: confirm `gh pr view <N>` shows `MERGED`, and the linked issue shows Closed (`gh issue view <N>`). If the issue is still open, close it with a comment linking the PR.
6. **Sync**: `git switch main && git pull --ff-only`, then delete the local branch.

A PR that is abandoned or superseded is closed with a comment explaining why, and its issue is updated accordingly. Never leave a PR as a stale draft or open without a reason.

## Don't
- Don't push directly to `main`.
- Don't push, open, or merge a PR unless the user asked.
- Don't push broken builds or failing tests.
