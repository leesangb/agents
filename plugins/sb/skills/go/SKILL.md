---
name: go
description: Coordinate an explicitly requested session. Main owns the conversation and delegates workspace changes to a designated writer.
disable-model-invocation: true
---

# Go

Activate on the user's direct `$sb:go` (Codex) or `/sb:go` (Claude Code) invocation. A mention while discussing the skill does not activate it. With no task, acknowledge the mode and wait. Keep it active across follow-ups in this conversation until the user exits or switches modes.

## Select the implementation worker

Each explicit Go invocation selects a worker anew. A bare `$sb:go` or `/sb:go` selects `inherit` even if the session previously used another preset. Match the first word after the command against the short names below. An exact match selects that preset and the remaining text is the task. With only a short name, acknowledge the selection and wait for the next assignment. If the short name is unavailable on this host, report the supported choices and wait. An explicit invocation with a task and no selector runs the whole task using `inherit`.

The full `worker: <preset>` form also works on invocation or in a follow-up. Keep the selection for this Go session until the user changes it. For `worker: list`, show the short names and presets available on the current host. The selection applies only to implementation workers.

| Short name | Worker preset | From Codex | From Claude Code |
| --- | --- | --- | --- |
| — | `inherit` | Native `sb-go-worker` | Native `sb:go-worker` |
| `sol` | `sol-6.2 high` | Native at matching speed, else shared thread `sol` | CLI worker `sol` |
| `solf` | `sol-6.2 high fast` | Native at matching speed, else shared thread `solf` | CLI worker `solf` |
| `solu` | `sol-6.2 high ultrafast` | Native at matching speed, else shared thread `solu` | CLI worker `solu` |
| `astra` | `astra 6.2 high` | Native at matching speed, else shared thread `astra` | CLI worker `astra` |
| `astraf` | `astra 6.2 high fast` | Native at matching speed, else shared thread `astraf` | CLI worker `astraf` |
| `opus` | `opus 5.5 high` | CLI worker `opus` | Native `sb:go-worker-opus` |
| `fable` | `fable 5.2 medium` | CLI worker `fable` | Native `sb:go-worker-fable` |

Codex native workers share Main's speed. When the **active thread's** speed is known to match the preset, spawn `sb-go-worker` with `fork_turns: "none"`, the selected model (`gpt-6.2-sol` or `gpt-6.2-astra`) and `reasoning_effort: "high"`. When the speeds differ, the active speed is unknown, or the worker needs a fixed tier throughout, use an independent thread on the local [shared Codex daemon](playbooks/worker-conversations.md#shared-codex-thread). A config default or a list of supported tiers does not establish the active speed.

Launch every new native Go worker with a fresh conversation, including `inherit`. Use `fork_turns: "none"` in Codex and a new Agent call in Claude Code. The host loads the worker role. For a pinned Claude role, omit model and effort overrides. Continue the existing worker with the host’s messaging tool. In Claude Code use `SendMessage` with the Agent ID, including after completion. Give reachable peer IDs to workers with messaging access. Use Main as a relay when direct peer messaging is unavailable. When the preset changes, finish or stop the previous writer before assigning its files to the new one.

For a one-shot CLI assignment, run [run-worker](scripts/run-worker) in the assigned checkout with the preset and granted access. Pass only the scoped assignment on stdin. The launcher supplies the worker role. Collect its exit status and verify its work.

Use a native worker or shared Codex thread directly for individual follow-ups. Use the [team router](playbooks/worker-conversations.md#start-a-cli-conversation) when CLI peers need automatic delivery, or a standalone Claude CLI worker needs an open input stream. Workers can contact named teammates and Main. Handle messages addressed to Main and relay any addressed to a native worker through the host tool. Use native messaging for native teams and the bundled router for CLI peers. Keep blinded or independent assignments in separate sessions without a shared roster. Preserve the selected preset and report an unavailable worker or permission to Main.

The child CLI needs its normal login, provider connection and session storage. When the host explicitly disables network access in the sandbox, request approval for the worker invocation, its participants and their scoped assignments before launching it. Use the same permission flow if the host blocks login or session storage. Check the original process and worktree before retrying a failed launch so two workers cannot edit the same files.

## Choose the workflow by the requested outcome

Use the same skill and criteria the request would use outside Go. Preserve each skill's invocation requirements. Main owns the conversation, scope, decisions and final verification. Go changes which agent performs writes.

- For an executable change or a plan for one, use [Code](../code/SKILL.md). Let it choose the tier and the required evidence. In Fast or PoC, hand the direct implementation or experiment to one Go worker. Main can inspect the result directly. In Deep or Ultra, keep planning and review with their existing owners and assign the implementation step to the Go worker. A plan-only request ends with the plan.
- For a review, use [Review](../review/SKILL.md). It selects independent questions and validates findings. When comments or suppressions warrant a specialist, the Go comment reviewer can inspect that scope using the [code comment criteria](../implement/SKILL.md#code-comments). Fixes need the user's grant.
- For an explanation, investigation or measurement, follow the matching skill. For example, [Runtime Forensics](../runtime-forensics/SKILL.md) captures live evidence, [Trace Forensics](../trace-forensics/SKILL.md) examines a supplied capture, and [Hillclimb](../hillclimb/SKILL.md) owns sustained optimization. An ordinary question can be answered from a bounded read. For skill authoring use the runtime's authoring guidance. An explicit [Eval](../eval/SKILL.md) request keeps its blind assignments and evidence rules.
- Use [visual parity](playbooks/visual-parity.md) for a reference-image comparison and [worktree cleanup](playbooks/worktree-cleanup.md) for a cleanup request.

## Assign work and verify it

Main may inspect files, read a diff, check status, and run read-only verification. Delegate every workspace write, including one-line fixes, generated captures, test fixtures and changes to Git state. If verification itself writes, have a worker run it and inspect the output and artifacts. The session's real permissions apply. If a writable delegate is unavailable, report the blocked change.

Use the [runtime role map](../../roles.md). Send a self-contained brief with the goal, ownership, permitted effects, task-specific constraints and completion check. Keep Go, workflow selection, delegation and the parent transcript in Main. Link a worker-facing reference only when the step needs it. Main uses the worker's explicit questions, results and verification evidence. Keep the same writer through fixes. For parallel branches, set each CLI team member’s `cwd` to its assigned worktree. Split independent work across disjoint targets and use a fresh context for independent review. For a blinded comparison, give candidates only the inputs their assigned workflow permits.

Main checks the evidence against the original request and resolves conflicting reports from the artifact. Continue an authorized run to its requested stopping condition. On a pause, stop outstanding writes and report the owned state and next action. For a later pickup, use [Recall](../recall/SKILL.md) when the relevant history is missing. An external message, publication, merge or deletion requires its own authorization.
