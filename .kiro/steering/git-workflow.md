---
inclusion: always
---

# Git and GitHub Standards

This project lives in a public GitHub repository (`gnart-gnart/minesweeper`). Work is tracked with GitHub Issues. Everything pushed is visible to the world.

Detailed procedures are in the skills: `git-branch`, `git-commit`, `git-push`, `github-issues`. Load the matching skill before doing that work.

## Core rules

- `main` is the stable trunk. Never commit or push directly to it. All work happens on a branch and merges through a pull request.
- One branch per issue. One logical change per commit.
- Every commit message starts with a type: `type: subject` (types: feat, fix, docs, style, refactor, perf, test, build, ci, chore, revert).
- Branch names: `type/<issue-number>-short-kebab-description`, e.g. `feat/12-flag-mode-toggle`.
- Never force push to `main`. Force push to your own feature branch only with `--force-with-lease`, and only when asked.
- Never commit secrets, keystores, API keys, `.env` files, or personal data. The repo is public.
- Run the project's tests and build (once they exist) before pushing.
- Review `git status` and `git diff --staged` before every commit. Stage files by name, not `git add .` or `git add -A`.

## Finish what you start

Follow the full flow: issue -> branch -> commits -> draft PR -> ready PR -> squash merge -> issue verified Closed -> branches deleted. Never leave an issue Open after its work is merged, or a PR in Draft/Open without a reason. Squash-merge is the default. Details are in `github-issues` and `git-push`.

## Agent behavior

- Committing is allowed when the user asks for it or the task clearly includes it. Pushing, opening PRs, closing issues, and any history rewrite require the user's explicit request.
- Never use `--no-verify`, `reset --hard`, `clean -fd`, or `push --force` unless the user explicitly asks.
- If the current branch, remote, or target differs from what the user described, stop and ask.
- Report what was committed or pushed (hash, branch, remote) when done.
