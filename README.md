# agents

The `sb` plugin provides implementation, review, and investigation skills for Codex and Claude Code.

## Install or update

Run the command for your runtime from this repository:

```sh
./install codex
./install claude
```

For Codex, rerun the installer after plugin changes and start a new session. For Claude Code, start a new session or run `/reload-plugins` to load changes.

Check your installation with `./install codex --check` or `./install claude --check`.

## Usage

Invoke skills as `$sb:<name>` in Codex or `/sb:<name>` in Claude Code.

Start with `code` or `review` and describe the outcome. Code compares candidate repairs when changing a shared API and fixing one caller have different effects. Review probes a plausible wrong behavior that the current checks would accept.

| Skill | Purpose |
| --- | --- |
| `code` | Plan, implement, and verify a change. Add investigation or review when caller impact, risk, or the requested coverage calls for it. |
| `go` | Invoke `$sb:go` in Codex or `/sb:go` in Claude Code to start an orchestration session. Use the existing SB workflow for the task. Main plans and verifies, and a designated worker makes workspace changes. The mode continues across follow-ups until you leave it. |
| `review` | Review code, PRs, plans, and designs. Ask for an independent review when you need a second judgment. |
| `interrogate` | Probe a change for functional failures and rerun each reported case. |
| `arena` | Compare independent solutions to the same task and verify the selected design. |
| `zoom-out` | Reconsider a proposed solution, compare ways to reach the same outcome, and identify what would change the recommendation. |
| `eval` | Invoke `$sb:eval` (Codex) or `/sb:eval` (Claude Code) directly to compare skill versions on matched tasks with blinded grading. |
| `how` | Explain how code works. |
| `why` | Investigate why code took its current shape. |

Browse [all skills](plugins/sb/skills) and [shared principles](plugins/sb/principles/index.md).

Review is read-only by default. To include fixes, say which findings to address. “Fix blockers” limits edits to validated blockers. “Fix all bugs” includes verified non-blocking bugs. Ask to apply design improvements if you want those included too.

Append a preset to the Go command in either host. For Sol 6.2 high, use `sol` (standard), `solf` (fast) or `solu` (ultrafast). For Astra 6.2 high, use `astra` (standard) or `astraf` (fast). In Codex, these presets use a native worker when its shared speed matches. For an unknown, different or fixed speed, Go can start an independent thread on the running local Codex daemon and reconnect to read, steer or resume it. This path uses Bun 1.3.13+ for the Unix WebSocket connection. The standalone CLI remains available. For Claude models, use `opus` or `fable`. For example, `$sb:go fable` in Codex delegates to Claude CLI, and `/sb:go fable` in Claude Code uses the native Fable worker.

Append a task to start immediately, or give the name alone to select the worker for your next request. Ordinary follow-ups keep the selection. A fresh `$sb:go` or `/sb:go` without a selector resets it to `inherit`. The full `worker: <preset>` form still works. Use `worker: list` to see that host's presets. Cross-provider workers use the selected provider's local CLI, login and model access. [Worker presets](plugins/sb/skills/go/SKILL.md#select-the-implementation-worker)

Go workers start with their own role and scoped assignment. Claude Code continues native workers by Agent ID. CLI teammates can work in separate Git worktrees using a per-worker `cwd` and exchange questions within the router, where all Codex entries share one team-owned app server. Main receives messages addressed to it and those it must relay to a native worker. CLI workers can continue the same conversation across follow-ups. [Worker conversations](plugins/sb/skills/go/playbooks/worker-conversations.md)

## Acknowledgements

This project draws heavily on [pstack by Lauren Tan](https://github.com/cursor/plugins/tree/main/pstack).
See [Third-Party Notices](plugins/sb/THIRD_PARTY_NOTICES.md) for attribution and license terms covering the adapted portions.
