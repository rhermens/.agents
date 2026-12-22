---
name: worktree-cleanup
description: Find stale Git worktrees, such as those in ~/.worktrees without an open tmux session, and remove them with their merged branches after approval. Use when asked to clean up, prune, or remove worktrees. Use the worktrees skill instead to create or configure worktrees.
license: MIT
compatibility: Requires bash, Git 2.31+, and awk. tmux matching requires tmux. Pull request state requires an authenticated GitHub CLI (`gh`).
metadata:
  author: Roy Hermens
  version: "1.0.1"
---

# Worktree Cleanup

Remove stale worktrees without losing uncommitted work, unpushed commits, or branches with open pull requests.

## Terms

- **Worktree root:** The directory that holds the worktrees. Default: `~/.worktrees`.
- **Source checkout:** The main checkout that owns a worktree. The inventory reports it as `repo`.
- **Open session:** A tmux session whose path or pane path is inside the worktree, or whose name is the worktree basename or starts with `<basename> `.

## Workflow

### 1. Collect the inventory

Run the read-only inventory script. Pass the worktree root if the user names a different one.

```sh
scripts/inventory.sh [root] | column -t -s $'\t'
```

The script fetches each worktree's remote to refresh `upstream`, `unpushed`, and PR state. Add `--no-fetch` to skip this.

### 2. Select candidates

Apply the user's selection criterion. Default criterion: no open session.

```text
candidate(w) ⇔ selected_by_user(w) ∧ tmux(w) = "-"
safe(w)      ⇔ dirty(w) = 0 ∧ untracked(w) = 0 ∧ unpushed(w) = 0 ∧ upstream(w) ∉ {none, gone}
```

- If no worktree is a candidate, report that and stop.
- If a candidate is not safe, report the reason. Exclude it unless the user explicitly authorizes data loss.
- If `upstream` is `gone` or `none`, check `git log --oneline <default-branch>..HEAD` against the remote default branch.
- If `ignored` is above zero, mention it. `git worktree remove` deletes ignored files such as copied `.env` files.

### 3. Classify each branch

| PR state | Branch action to propose |
|---|---|
| `MERGED` | Delete the local branch. |
| `CLOSED` | Ask. The work was not merged. |
| `OPEN` | Keep the local branch. |
| `none` or `?` | Keep the local branch. |

### 4. Ask for approval

Ask one question that lists each candidate with its source checkout, branch, PR state, and safety status.

Offer these options:

1. Recommended: remove the safe worktrees and delete only merged branches.
2. Remove the safe worktrees and all their local branches.
3. Remove only worktrees with merged pull requests.
4. Remove worktrees only. Keep every branch.

Treat the original request as approval only if it names the exact worktrees and branch actions.

### 5. Remove the approved resources

Run each command from its source checkout:

```sh
git -C <repo> worktree remove <path>
git -C <repo> branch -d <branch>
```

- If `git worktree remove` refuses, stop for that worktree and report the Git message.
- If `git branch -d` reports "not yet merged to HEAD" but merged to its upstream, the deletion succeeded. Explain this in the report.
- If `git branch -d` refuses because of a squash merge, compare the local tip with `origin/<branch>`. Ask before running `git branch -D`.
- Kill a tmux session only if the user asked for it.

Never use `git worktree remove --force` without explicit authorization to discard the reported changes.

### 6. Verification

Run the inventory script again with `--no-fetch`. Confirm that each removed worktree is absent. Run `git -C <repo> worktree prune --dry-run` and report stale entries.

## Report

List:

- each removed worktree, with its source checkout,
- each deleted branch and each kept branch, with the reason,
- each skipped candidate and the reason,
- every Git warning,
- the worktrees that remain in the root.
