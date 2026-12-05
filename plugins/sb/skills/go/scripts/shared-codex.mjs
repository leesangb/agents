// The managed daemon speaks WebSocket over a private Unix socket.
import { realpathSync } from "node:fs";

const [model, serviceTier, sandbox, action = "start", threadId, turnId, ...extra] = Bun.argv.slice(2);
const ids = { start: 0, "--resume": 1, "--read": 1, "--steer": 2, "--interrupt": 2 };
const supplied = [threadId, turnId, ...extra].filter(Boolean);
if (!Object.hasOwn(ids, action) || ids[action] !== supplied.length ||
    supplied.some(id => !/^[\da-f]{8}(?:-[\da-f]{4}){3}-[\da-f]{12}$/.test(id))) {
  throw new Error("Expected --shared [--resume THREAD | --read THREAD | --steer THREAD TURN | --interrupt THREAD TURN]");
}

async function connect() {
  const daemon = Bun.spawnSync(["codex", "app-server", "daemon", "version"]);
  if (daemon.exitCode !== 0) throw new Error("Cannot reach the local Codex daemon: " + daemon.stderr.toString().trim());
  const {status, socketPath} = JSON.parse(daemon.stdout.toString());
  if (status !== "running" || !socketPath) throw new Error("A running local Codex daemon is required for --shared");
  const socket = new WebSocket("ws+unix://" + socketPath);
  await new Promise((resolve, reject) => {
    socket.onopen = resolve;
    socket.onerror = () => reject(new Error("Could not connect to the local Codex daemon"));
  });

  let serial = 0;
  // This client sends one request at a time. Notifications belong to the running thread.
  async function request(method, params) {
    if (socket.readyState !== WebSocket.OPEN) throw new Error("Codex daemon disconnected");
    const id = ++serial;
    return new Promise((resolve, reject) => {
      socket.onclose = () => reject(new Error(`Disconnected during ${method}; inspect the thread before retrying`));
      socket.onmessage = ({data}) => {
        const event = JSON.parse(data);
        if (event.id !== id || event.method) return;
        if (event.error) reject(new Error(`${method}: ${event.error.message}`));
        else resolve(event.result);
      };
      socket.send(JSON.stringify({id, method, params}));
    });
  }
  return {socket, request};
}

async function run() {
  const needsMessage = ["start", "--resume", "--steer"].includes(action);
  const text = needsMessage ? await Bun.stdin.text() : "";
  if (needsMessage && !text.trim()) throw new Error("Missing message on stdin");
  const {socket, request} = await connect();
  try {
    await request("initialize", {clientInfo: {name: "sb-go", version: "1"}});
    socket.send('{"method":"initialized"}');
    const cwd = realpathSync(".");
    let opened;
    let brief = text;
    if (action === "start") {
      const roleFile = new URL("../../../agents/go-worker.md", import.meta.url);
      const instructions = (await Bun.file(roleFile).text()).replace(/^---\n[\s\S]*?\n---\n/, "").trim();
      brief = instructions + "\n\n" + text;
      opened = await request("thread/start", {cwd, model, serviceTier, sandbox, approvalPolicy: "never",
        config: {model_reasoning_effort: "high"}});
    } else {
      opened = await request("thread/resume", {threadId, excludeTurns: true});
    }
    const thread = opened.thread.id;
    if ((threadId && thread !== threadId) || realpathSync(opened.cwd) !== cwd ||
        opened.model !== model || opened.serviceTier !== serviceTier || opened.reasoningEffort !== "high" ||
        opened.approvalPolicy !== "never" || opened.sandbox.type !== (sandbox === "read-only" ? "readOnly" : "workspaceWrite")) {
      throw new Error(`Thread ${thread} does not match this checkout, preset or permission grant`);
    }
    const input = [{type: "text", text: brief}];
    if (action === "--read") {
      const {data} = await request("thread/turns/list", {threadId: thread, limit: 1, itemsView: "full"});
      const turn = data[0];
      const answer = turn?.items.findLast(item => item.type === "agentMessage" && item.phase !== "commentary");
      return {threadId: thread, turnId: turn?.id, status: turn?.status ?? "idle", text: answer?.text, error: turn?.error};
    }
    if (action === "--steer") {
      const accepted = await request("turn/steer", {threadId: thread, expectedTurnId: turnId, input});
      return {threadId: thread, turnId: accepted.turnId, status: "steerAccepted"};
    }
    if (action === "--interrupt") {
      await request("turn/interrupt", {threadId: thread, turnId});
      return {threadId: thread, turnId, status: "interruptRequested"};
    }
    if (opened.thread.status?.type === "active") {
      throw new Error("Thread is active. Read its current turn and steer it instead of starting another.");
    }
    // Leave a recovery handle even if the connection drops during turn/start.
    console.error(`Go worker thread: ${thread}`);
    const {turn} = await request("turn/start", {threadId: thread, input});
    return {threadId: thread, turnId: turn.id, status: turn.status};
  } finally {
    socket.close();
  }
}

try {
  console.log(JSON.stringify(await run()));
} catch (error) {
  console.error(error.message);
  process.exitCode = 1;
}
