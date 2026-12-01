# Worker conversations

Main chooses participants, assigns each one a name and ownership, and keeps the user conversation. Share only the role summaries that teammates need. Send private task inputs to their intended recipient. Give native workers the same roster and tell them how to address peers with the host's messaging tool. If a host only exposes messaging to Main, forward the original sender and message.

## Start a CLI conversation

From the assigned checkout, launch `run-worker team <roster.json>` with Bash and jq and keep its stdin open. Use a private temporary roster created by Main. The keys are stable names within this conversation. Each CLI entry specifies the selected preset, granted access and owned work. A native entry refers to a worker Main has already spawned.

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

Workers receive their identity, the roster and the coordinator's name automatically on first delivery. Their final reply can start with `TO fixtures:` or `TO main:`. The router forwards one addressed message per completed turn. Plain final replies go to Main. Read `message` events to follow the conversation. Answer questions addressed to Main, and check reported results at the assigned entry point.

For a mixed team, register the native worker as `{"native":true,"role":"..."}`. On a message addressed to that worker, send the text and actual sender through the host tool. Return its reply on stdin, for example `{"sender":"reviewer","to":"parser","text":"The empty-input fixture already exists."}`. Only Main and registered native workers can originate messages through stdin. Keep independent review or blinded evaluation outside this team.

## Follow up and close

Normal messages wait for the recipient's next turn. To change direction on an active Codex turn, send `{"to":"parser","steer":true,"text":"Limit the change to the parser."}` after its `started` event. A `steered` event confirms acceptance. Claude processes follow-ups after its current response. An `undelivered` event includes the original message so Main can decide what to do. The router returns control to Main after 12 consecutive automatic peer deliveries.

Save each worker's `session` event. After the task is complete, close stdin or send `{"close":true}`. The router drains pending CLI turns and exits. To continue later, set the worker's `session` to its saved UUID in the roster, keep the same checkout, preset and granted access, and send only the new message. For one follow-up without peer routing, pipe the message into `run-worker <preset> <access> --resume <session-id>`. Check any failed turn and the checkout before replaying an assignment.
