---
name: git-branch
description: Create, name, update, and clean up git branches for this project. Use when starting work on an issue, creating a branch, choosing a branch name, or syncing with main.
---

# Git branches

## Trunk
`main` is the trunk and default branch on GitHub. If a local `master` exists, rename it with `git branch -M main` before the first push.

## Naming
Format: `type/<issue-number>-short-kebab-description`

- `type` is one of the commit types: `feat`, `fix`, `docs`, `style`, `refactor`, `perf`, `test`, `build`, `ci`, `chore`.
- Include the GitHub issue number when one exists. Use `type/short-description` only for work with no issue.
- Lowercase, hyphens only, no spaces, underscores, or personal names. Aim for 5 words or fewer.
- Examples: `feat/12-flag-mode-toggle`, `fix/27-first-tap-mine`, `docs/3-contributing-guide`, `chore/setup-linting`.

## Workflow
1. Make sure the working tree is clean: `git status`.
2. Branch from an up-to-date main: `git switch main && git pull --ff-only && git switch -c <branch-name>`.
3. Keep the branch short-lived and scoped to one issue. Split unrelated work into a new branch.
4. To pick up changes from main, prefer `git rebase main` for an unpushed branch. Use `git merge main` once the branch is pushed or shared.
5. After the PR merges, delete the branch: `git branch -d <name>` locally, and remove the remote branch if GitHub did not do it automatically.

## Don't
- Don't work directly on `main`.
- Don't reuse a merged branch for new work.
- Don't rebase or force push a branch others may have pulled.
