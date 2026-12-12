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
while read -r preset model tier access; do
  printf '%s\n' "$task" | "$runner" "$preset" "$access"
  grep -Fx "$model" arguments
  grep -Fx "service_tier=\"$tier\"" arguments
  grep -Fx 'model_reasoning_effort="high"' arguments
  grep -Fx "$access" arguments
done <<'PRESETS'
sol gpt-6.2-sol default workspace-write
solf gpt-6.2-sol fast workspace-write
solu gpt-6.2-sol ultrafast workspace-write
astra gpt-6.3-astra default read-only
astraf gpt-6.3-astra fast read-only
PRESETS

grep -Fx "$task" brief
worker_body=$(sed '1d; 2,/^---$/d' "$plugin_root/agents/go-worker.md")
case "$(cat brief)" in *"$worker_body"*) ;; *) exit 1 ;; esac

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

session=2de7b6e4-124b-4971-8fea-0e31439d2801
for preset in solu opus; do
  printf '%s\n' "$task" | "$runner" "$preset" read-only --resume "$session"
  grep -Fx "$session" arguments
  [ "$(cat brief)" = "$task" ]
done
