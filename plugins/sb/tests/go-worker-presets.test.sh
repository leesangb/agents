#!/bin/sh
set -eu

plugin_root=$(CDPATH= cd -- "$(dirname -- "$0")/.." && pwd)
runner="$plugin_root/skills/go/scripts/run-worker"
scratch=$(mktemp -d)
trap 'rm -rf "$scratch"' EXIT
cd "$scratch"

# Capture what the model CLI receives without using either provider account.
cat > codex <<'STUB'
#!/bin/sh
printf '%s\n' "$@" > arguments
cat > brief
exit "${WORKER_EXIT:-0}"
STUB
chmod +x codex
cp codex claude
export PATH="$scratch:$PATH"

task='Put the literal $(date) in caption.txt.'
printf '%s\n' "$task" | "$runner" sol workspace-write
grep -Fx 'gpt-6.2-sol' arguments
grep -Fx 'service_tier="ultrafast"' arguments
grep -Fx 'model_reasoning_effort="high"' arguments
grep -Fx 'workspace-write' arguments
grep -Fx "$task" brief
worker_body=$(sed '1d; 2,/^---$/d' "$plugin_root/agents/go-worker.md")
case "$(cat brief)" in *"$worker_body"*) ;; *) exit 1 ;; esac

printf '%s\n' "$task" | "$runner" astra read-only
grep -Fx 'gpt-6.2-astra' arguments
grep -Fx 'read-only' arguments
if grep -q 'ultrafast' arguments; then exit 1; fi

status=0
printf '%s\n' "$task" | WORKER_EXIT=19 "$runner" opus workspace-write || status=$?
[ "$status" -eq 19 ]
grep -Fx 'claude-opus-5-5' arguments
grep -Fx 'high' arguments
grep -Fx 'acceptEdits' arguments

printf '%s\n' "$task" | "$runner" fable read-only
grep -Fx 'claude-fable-5-2' arguments
grep -Fx 'medium' arguments
grep -Fx 'plan' arguments
grep -Fx 'Read,Glob,Grep' arguments
