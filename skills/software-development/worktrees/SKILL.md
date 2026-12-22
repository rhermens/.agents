---
name: worktrees
description: Create or reopen Git worktrees with the rhermens/wt CLI. Use for .wt.lua, worktree paths, and copy, link, or command setup.
license: MIT
compatibility: Requires Git and rhermens/wt. This skill documents the release series with tmux support split into tmuxl.
metadata:
  author: Roy Hermens
  version: "2.0.0"
---

# Worktrees

Use `wt` for Git worktrees. Use [session-management](../session-management/SKILL.md) for tmux session setup and session context.

## Workflow

1. Read `man wt` or `wt --help` for the installed version. Older builds bundled tmux support; the split `wt` has no built-in session API.
2. Confirm the source checkout and existing worktrees:

   ```sh
   git rev-parse --show-toplevel
   git status --short --branch
   git worktree list
   ```

3. Read `~/.config/wt/config.lua` and the source checkout's `.wt.lua` if they exist. User configuration loads first. Copy, link, and command actions accumulate.
4. Resolve the target path before running `wt`. Relative targets use `wt.worktrees_directory()`, which defaults to the source checkout. Absolute targets are used as given.
5. If the destination exists, verify that Git lists it as a worktree on the intended branch. If it does not match, stop and ask.
6. If setup intent is unclear, stop and ask. Lua can execute commands while loading, and `wt` has no dry-run mode.
7. Run `wt` from the intended source checkout:

   ```sh
   wt feature-login
   ```

`--cwd` changes repository discovery, not the process directory. Copy and link actions can still depend on the process directory.

For a new target, `wt` uses the basename as the branch name. It checks out that branch if it exists. Otherwise, it creates the branch from the source checkout's `HEAD`.

If the worktree already exists, `wt` reapplies setup. This can overwrite copied files or report existing-link errors. If you only need a session for an existing worktree, use `tmuxl` directly.

## Configure setup

Use the repository's `.wt.lua` for repository automation. Use `~/.config/wt/config.lua` only for defaults that apply across repositories.

```lua
wt.worktrees_directory("../worktrees")
wt.copy({ src = ".env.example" })
wt.copy({ glob = "config/*.local", glob_ignore = "config/private*" })
wt.link({ src = "node_modules" })
wt.command("pnpm install")
```

- Keep `src` paths relative to the source checkout.
- If a glob can reach nested worktrees or private files, narrow it or use `glob_ignore`.
- Get approval before adding secrets to configuration or copying them into a worktree.
- Access arguments after `--` through the zero-indexed `wt.args` table.
- Shell-quote each value used to construct a `wt.command` string, including paths and `wt.args` values.

If setup should launch `tmuxl`, call it through `wt.command`. Read `wt.worktree` after the directory setting is final. If a configuration file changes the directory later, a previously constructed command still contains the old path. Inspect the `tmuxl` configuration before running the hook. If the hook launches the session, do not launch it again.

## Verification

```sh
git worktree list
git -C "$worktree" status --short --branch
git -C "$worktree" branch --show-current
```

Verify requested copies. Verify that each symlink resolves to the intended source: some `wt` builds report success for self-referential links.

Review all `wt` output. Setup commands can fail even when `wt` exits successfully. If setup launched `tmuxl`, follow the session verification in `session-management`.

Report the source checkout, worktree path, branch, configuration files, verified setup actions, and warnings.

## Clean up

`wt` does not provide cleanup commands. Use [worktree-cleanup](../worktree-cleanup/SKILL.md) for stale worktree inventory or removal.

For one worktree, inspect its status and any branch commits that would be lost. After explicit approval, use `git worktree remove` and, if requested, `git branch -d` from the source checkout. Use `--force` or `git branch -D` only if the user approves discarding the reported changes or commits.
