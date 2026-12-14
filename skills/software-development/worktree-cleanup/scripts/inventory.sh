#!/usr/bin/env bash
# Report cleanup facts for each Git worktree under a root directory. Read-only except `git fetch`.
# Usage: inventory.sh [root] [--no-fetch]
#   root        Directory that holds worktrees. Default: ~/.worktrees
#   --no-fetch  Skip `git fetch` (remote-tracking refs may be stale).
# Output (tab-separated, one header row):
#   path  repo  branch  tmux  dirty  untracked  ignored  unpushed  upstream  pr
# Columns:
#   repo      Main checkout that owns the worktree.
#   tmux      Matching session names, or "-". A session matches when its path or
#             any pane path is inside the worktree, or its name is the worktree
#             basename or starts with "<basename> ".
#   dirty     Count of modified tracked files.
#   untracked Count of untracked, non-ignored files.
#   ignored   Count of ignored entries; `git worktree remove` deletes them silently.
#   unpushed  Commits not on the upstream, or "?" without an upstream.
#   upstream  Upstream ref, "gone" if deleted on the remote, or "none".
#   pr        "<number>:<state>" from gh, "none", or "?" if gh is unavailable.
set -euo pipefail

root="$HOME/.worktrees"
fetch=1
for arg in "$@"; do
  case "$arg" in
    --no-fetch) fetch=0 ;;
    -h|--help) sed -n '2,19p' "$0"; exit 0 ;;
    -*) echo "unknown option: $arg" >&2; exit 2 ;;
    *) root="$arg" ;;
  esac
done
[[ -d "$root" ]] || { echo "not a directory: $root" >&2; exit 1; }
root=$(cd "$root" && pwd -P)

tmux_rows=""
if command -v tmux >/dev/null && tmux list-sessions >/dev/null 2>&1; then
  tmux_rows=$(
    tmux list-sessions -F '#{session_name}	#{session_path}'
    tmux list-panes -a -F '#{session_name}	#{pane_current_path}'
  )
fi
have_gh=0
command -v gh >/dev/null && gh auth status >/dev/null 2>&1 && have_gh=1

printf 'path\trepo\tbranch\ttmux\tdirty\tuntracked\tignored\tunpushed\tupstream\tpr\n'

shopt -s nullglob
for dir in "$root"/*/ "$root"/*/*/; do
  dir=${dir%/}
  [[ -f "$dir/.git" ]] || continue
  real=$(cd "$dir" && pwd -P)
  base=${dir##*/}

  common=$(git -C "$dir" rev-parse --path-format=absolute --git-common-dir)
  repo=${common%/.git}
  branch=$(git -C "$dir" branch --show-current)
  [[ -n "$branch" ]] || branch="(detached)"

  sessions=$(printf '%s\n' "$tmux_rows" | awk -F'\t' -v p="$real" -v b="$base" '
    NF >= 1 && ($2 == p || index($2, p "/") == 1 || $1 == b || index($1, b " ") == 1) { print $1 }
  ' | sort -u | paste -sd, -)
  [[ -n "$sessions" ]] || sessions="-"

  status=$(git -C "$dir" status --porcelain --ignored)
  dirty=$(grep -cv '^[?!][?!] ' <<<"$status" || true)
  untracked=$(grep -c '^?? ' <<<"$status" || true)
  ignored=$(grep -c '^!! ' <<<"$status" || true)

  if (( fetch )); then git -C "$dir" fetch -q --prune 2>/dev/null || true; fi
  upstream=$(git -C "$dir" rev-parse --abbrev-ref --symbolic-full-name '@{u}' 2>/dev/null || true)
  if [[ -z "$upstream" ]]; then
    configured=$(git -C "$dir" config "branch.$branch.merge" 2>/dev/null || true)
    if [[ -n "$configured" ]]; then upstream="gone"; else upstream="none"; fi
    unpushed="?"
  else
    unpushed=$(git -C "$dir" rev-list --count '@{u}..HEAD')
  fi

  pr="?"
  if (( have_gh )) && [[ "$branch" != "(detached)" ]]; then
    pr=$(cd "$dir" && gh pr list --head "$branch" --state all --limit 1 \
      --json number,state --jq '.[0] | if . then "\(.number):\(.state)" else "none" end' 2>/dev/null || echo "?")
  fi

  printf '%s\t%s\t%s\t%s\t%s\t%s\t%s\t%s\t%s\t%s\n' \
    "$dir" "$repo" "$branch" "$sessions" "$dirty" "$untracked" "$ignored" "$unpushed" "$upstream" "$pr"
done
