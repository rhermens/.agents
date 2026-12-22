---
name: dispatch
description: Dispatch a coding ticket to a Pi worker in a Git worktree. Use to resolve a repo and branch, find a worker, or create a missing session. Use delegate to send directly to a named session.
license: MIT
compatibility: Requires Git, tmux, interactive Pi, rhermens/wt, and rhermens/tmuxl.
metadata:
  author: Roy Hermens
  version: "1.0.0"
---

# Dispatch

Hand off a coding task once. Use [worktrees](../../software-development/worktrees/SKILL.md) for worktree setup, [session-management](../../software-development/session-management/SKILL.md) for session setup, and [delegate](../delegate/SKILL.md) for pane delivery.

## Workflow

### Resolve the repo and ticket

1. Require an explicit repo or source checkout, exact ticket key or branch, and task. Ask for missing inputs.
2. Resolve the source to a Git checkout root. If the repo name matches several checkouts, ask which checkout to use. Use `git worktree list --porcelain` to find the worktree on the exact branch. Use the ticket key as the branch name unless the user specifies otherwise.
3. List tmux sessions and panes on the same server as `delegate`. Compare session names and start paths against the resolved repo and branch. Use the actual session name and ID. The setup hook can pass `<branch> (<repo>)` and an optional ticket title to `tmuxl`. Account for configured overrides and normalization (`.` and `:` become `_`).
4. Verify the worktree's Git common directory matches the source checkout's and its branch matches the target. For a worker pane, verify its current directory is in that worktree. A ticket prefix or matching directory basename alone is not evidence.
5. If several sessions or panes fit, or a plausible match cannot be verified, ask with the candidate checkout paths and session or pane IDs. If tmux inspection fails for a reason other than no server or no sessions, stop rather than assuming absence.

Prepare one handoff with the resolved repo and ticket or branch, task, acceptance criteria, relevant context, constraints, and origin per `delegate`. Omit credentials.

### If the session has a worker

- Run the `delegate` finder with the exact session name. Filter its results to the resolved session and verify the Pi pane by ID. If only a non-Pi agent is present, report it and ask how to proceed.
- Inspect the pane as in `delegate`. If Pi is busy or its state is unclear, ask before sending. Explain that submitting to active Pi can steer the current turn. If a modal prompt or another draft is present, wait for a clear input box.
- Recheck the pane and input state immediately before sending. Use the `delegate` send and verification steps. Use its one-Enter fallback only if the handoff is visibly unsubmitted in a clear Pi input box.

### If the session has no agent

- Report that the session exists without an agent. Ask before starting Pi. Do not rerun worktree or session setup.
- If approved, recheck the session, worktree, and agent state. If an agent appeared, use the worker workflow instead.
- If the session still has no agent, start Pi without a prompt in a new window in the verified worktree: `tmux new-window -d -P -F '#{pane_id}' -t "${session_id}:" -c "$worktree" pi`.
- Verify the new pane and use the worker workflow to send the handoff.

### If there is no session

1. If the worktree is missing, follow `worktrees` to resolve the destination and inspect setup. If `wt` cannot represent the exact branch, ask instead of renaming it.
2. Follow `session-management` to inspect the session layout and naming. If worktree setup launches a session, verify the hook before running `wt`.
3. Ask for approval to create the missing resources. State the worktree path and intended session name or naming rule.
4. Recheck the worktree and session after approval. If a session appeared, switch to its workflow.
5. If the worktree is still missing, run `(cd -- "$source_checkout" && wt "$branch")` once. Verify the resulting worktree and review any warnings.
6. If `wt` launched the session, verify it. If its session hook failed, report the failure and inspect the server before retrying.
7. If a session is still missing and no hook attempted to launch it, use `tmuxl` to launch it once in the verified worktree. Do not rerun `wt` for an existing worktree.
8. Verify the session and Pi pane. If Pi is present, follow the worker workflow to send the handoff. Otherwise, follow the no-agent workflow.

## Report

State the repo/source checkout, ticket or branch, actual tmux session, and pane if verified. Report **started** if Pi began the task or **queued** if Pi shows the handoff in its queue. Otherwise report **not sent** or **delivery unverified**, with the reason. If delivery is unverified, do not resend. Include any setup warnings. Do not wait for the task to finish.
