# Worktree and simulator cleanup

1. Record `df -h /` and run the bundled [worktree audit](../scripts/worktree-audit.sh) with the repository path and `-b <base-ref>` when PRs target a nondefault base. Check the freshness of local refs if the merge state matters. Supply `--transcripts <directory>` only for an explicitly scoped session directory. Use Git's actual worktree list for paths.
2. Treat buckets as leads. Check candidate paths against active and pinned sessions, including child worktrees an active agent owns. An unknown session state needs confirmation before removal. Delegate reading relevant scoped evidence when long.
3. Inspect the branch, head, status and exact untracked files for every candidate. A missing upstream or detached HEAD may hold unique work. Show changes and resolve uncertainty with the owner before irreversible loss. Include untracked and ignored files when relevant.
4. Give a worker the exact authorized paths and reasons. Recheck each immediately before removal, use ordinary `git worktree remove` for verified clean paths and preserve branch refs. Use force only for a specifically authorized, fully inspected dirty target. Verify the resulting worktree list and disk usage.
5. Inspect simulator clones, unavailable devices, old runtimes, build products and caches only within requested cleanup scope. In particular, identify concrete device/runtime IDs and unused caches before a worker removes user state. Keep active runtimes and user-retained data.

Report before/after disk usage, removed paths, and each retained candidate with its reason.
