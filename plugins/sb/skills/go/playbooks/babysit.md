# PR monitoring

A status request ends after one observation. For a watch, establish the requested PRs and stopping condition, such as CI completion, resolution of review threads, or readiness to merge. On GitHub use the bundled [PR watcher](../scripts/watch-pr/watch-pr). Pass `--status-only` for one observation. On another forge use its native check and review status.

Match checks, conflicts and review threads to the current head. Verify an automated review claim against the source and callers using [Review](../../review/SKILL.md). Send an authorized fix to the writer who owns the affected branch. Distinguish an introduced failure from an existing failure or an intermittent check. Recheck any new head before reporting readiness.

Report the concrete blocker or observed terminal state. A monitoring request by itself grants no authority to post replies, change branch history or merge. If landing is requested, use [PR delivery](shipping.md).
