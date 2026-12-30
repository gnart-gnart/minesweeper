---
name: git-commit
description: Stage and write git commits for this project with a required type prefix. Use whenever creating a commit, writing a commit message, or deciding how to split changes into commits.
---

# Git commits

## Message format
```
type: short imperative subject

Optional body explaining what and why (not how). Wrap at 72 chars.

Refs #12
```

With an optional scope: `type(scope): subject`, e.g. `fix(board): reveal adjacent empty cells`.

## Types
| Type | Use for |
|---|---|
| `feat` | New user-facing feature or behavior |
| `fix` | Bug fix |
| `docs` | Documentation only |
| `style` | Formatting, whitespace, no logic change |
| `refactor` | Code restructure with no behavior change |
| `perf` | Performance improvement |
| `test` | Adding or fixing tests |
| `build` | Build system, dependencies, packaging |
| `ci` | CI/CD configuration |
| `chore` | Maintenance, tooling, config, repo housekeeping |
| `revert` | Reverting a previous commit |

Pick the type that describes the primary purpose. If a commit needs two types, split it.

## Subject rules
- Imperative mood: "add flag toggle", not "added" or "adds".
- Lowercase after the type, no trailing period.
- 50 characters or fewer after the prefix where possible, 72 hard limit.
- Describe the change, not the activity: `fix: stop timer on game over`, not `fix: some bugs`.

## Body and footer
- Add a body when the why isn't obvious from the subject.
- Reference issues in the footer: `Refs #12` while work continues, `Closes #12` / `Fixes #12` when the commit completes it.
- Breaking change: add `!` after the type (`feat!: ...`) and a `BREAKING CHANGE:` line in the footer.

## Process
1. `git status` and `git diff` to see what changed.
2. Stage specific files (`git add path/to/file`). Use `git add -p` to split unrelated hunks. Avoid `git add .` and `git add -A`.
3. `git diff --staged` and confirm nothing unwanted is included: secrets, `.env`, build output, editor files, large binaries.
4. Commit: `git commit -m "type: subject"` (add a second `-m` for a body).
5. Confirm with `git log -1 --stat`.

## Standards
- One logical change per commit. Each commit should build and pass tests.
- Commit early and often on a branch. Small commits are easy to review and revert.
- Don't commit commented-out code, debug prints, or unfinished work (use a clearly marked `chore: wip` only on a private branch, and squash before the PR).
- Fix a mistake in your last unpushed commit with `git commit --amend`. Never amend or rewrite pushed commits on a shared branch.
- Never use `--no-verify` to skip hooks.
