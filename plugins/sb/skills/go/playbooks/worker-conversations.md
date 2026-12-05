# Worker conversations

Main chooses participants, assigns each one a name and ownership, and keeps the user conversation. Give each native worker its own brief, the names of reachable peers, the coordinator's name and the host's messaging method. Use a fresh conversation for each new assignment owner. Resume only that worker's own session for follow-ups. If a host only exposes messaging to Main, forward the original sender and message.

## Shared Codex thread

For a fixed-speed Codex worker in Codex, use `run-worker <preset> <access> --shared` in the assigned checkout. This optional client uses Bun 1.3.13+ and the running local Codex daemon. If either is unavailable before submission, use the standalone CLI with the same preset and grant. The ordinary CLI and team router require no Bun.

Pipe the scoped assignment to the command. It returns the thread and turn IDs when the daemon accepts the work. Main can disconnect and later run the same command with one of these suffixes:

| Suffix after `--shared` | Action |
| --- | --- |
| `--read THREAD` | Read the latest turn status and its last response. Match the turn ID and completed status before using the result. |
| `--steer THREAD TURN` | Send stdin to that active turn. |
| `--resume THREAD` | Start a follow-up turn from stdin after the previous turn ends. |
| `--interrupt THREAD TURN` | Request cancellation and use `--read` to confirm it. |

Use IDs returned for this assignment, with the original checkout, preset and access. A detached turn continues when its client exits. On a pause, interrupt outstanding work. If a submission loses its reply, read the recorded thread before retrying.

## Start a CLI conversation

From the assigned checkout, launch `run-worker team <roster.json>` with Bash and jq and keep its stdin open. Use a private temporary roster created by Main. The keys are stable names within this conversation. Each CLI entry specifies the selected preset, granted access and owned work. Set its optional `cwd` to an existing worktree directory. Relative paths resolve from the router’s launch directory, which is also the default. The host owns an already-spawned native worker’s working directory. Use a CLI entry when the host cannot start that worker in the required checkout. Codex entries run as separate threads on one app server owned by this team. Closing the team cleans up that server and its workers. The user's shared daemon has its own lifecycle. A native entry refers to a worker Main has already spawned.

```json
{
  "parser": {"preset": "solu", "access": "workspace-write", "role": "Own the parser implementation."},
  "fixtures": {"preset": "opus", "access": "read-only", "role": "Check existing fixtures and answer parser questions."}
}
```

Wait for the `ready` event. Send one JSON object per line on stdin, with a JSON encoder so multiline text is preserved. For example:

```json
{"to":"parser","text":"Implement the agreed input format. Ask fixtures which example covers an empty input."}
```

Pass later messages to the same process. Use a writable stdin session in a terminal host. In a shell host that runs each command separately, use a private FIFO: start a background subshell that opens the FIFO read/write on fd 3 and execs the router with stdin from fd 3. Append JSON lines to the FIFO and read the router's stdout event log. Close with the explicit close command below.

The launcher supplies each CLI worker's role and messaging instructions. CLI peers exchange messages inside the router. Its `message` events carry only questions or results addressed to Main and messages Main must forward to native workers.

For a mixed team, register the native worker as `{"native":true,"role":"..."}`. On a message addressed to that worker, send the text and actual sender through the host tool. Return its reply on stdin, for example `{"sender":"reviewer","to":"parser","text":"The empty-input fixture already exists."}`. Only Main and registered native workers can originate messages through stdin. Keep independent review or blinded evaluation outside this team.

## Parallel worktrees

Create one worktree and branch per independent change from the agreed base. For example, launch the router from the integration checkout and set the parser worker’s `cwd` to `../parser` and the fixtures worker’s to `../fixtures`. Send each its assignment. A peer can ask about an interface or exchange a commit ID while each worker edits its own files. The router keeps the team connected across directories.

Have each worker verify its change in its worktree. When integration is authorized, commit each change on its branch, merge the branches into the integration checkout, and run the check that requires both changes. Use the original worktree when resuming each worker.

## Follow up and close

Normal messages wait for the recipient's next turn. To change direction on an active Codex turn, send `{"to":"parser","steer":true,"text":"Limit the change to the parser."}` after its `started` event. A `steered` event confirms acceptance. Claude processes follow-ups after its current response. An `undelivered` routing event identifies the sender, target and reason so Main can ask the sender to retry. The router returns control to Main after 12 consecutive automatic peer deliveries.

Save each worker's `session` event. After the task is complete, close stdin or send `{"close":true}`. The router drains pending CLI turns and exits. To continue later, set the worker's `session` to its saved UUID in the roster, keep the same checkout, preset and granted access, and send only the new message. For one follow-up without peer routing, pipe the message into `run-worker <preset> <access> --resume <session-id>`. Check any failed turn and the checkout before replaying an assignment.
