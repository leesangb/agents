#!/bin/bash
set -eo pipefail
runner=$(cd "$(dirname "$0")/../skills/go/scripts" && pwd)/run-worker
scratch=$(mktemp -d)
team_pid=''
cleanup() {
  if [[ -n $team_pid ]]; then kill -TERM "$team_pid" 2>/dev/null || :; wait "$team_pid" || :; fi
  rm -rf -- "$scratch"
}
trap cleanup EXIT
cd "$scratch"
mkdir "parser tree"
export PATH="$scratch:$PATH"

cat > claude <<'STUB'
#!/bin/sh
exec jq --unbuffered -c '
  .message.content |
  if contains("You are parser.") and (env.PWD|endswith("/parser tree")) and contains("Coordinator: main") and contains("fixtures") and (contains("fixture-only context") | not) and endswith("FROM main\nstart") then
    "TO fixtures: which input?\nKeep this line.\n"
  elif contains("You are fixtures.") and contains("fixture-only context") and (contains("parser-only context") | not) and endswith("FROM parser\nwhich input?\nKeep this line.\n") then
    "TO parser:\tempty"
  elif . == "FROM fixtures\nempty" then "TO native-review: verify empty"
  elif . == "FROM native-review\nverified" then "TO main: done"
  else error("Unexpected worker input") end |
  {type:"system",subtype:"init",session_id:"2de7b6e4-124b-4971-8fea-0e31439d2801"},
  {type:"result",subtype:"success",result:.}'
STUB
chmod +x claude
cat > roster <<'JSON'
{"parser":{"access":"read-only","preset":"opus","role":"parser-only context","cwd":"parser tree"},
 "fixtures":{"access":"read-only","preset":"opus","role":"fixture-only context"},
 "native-review":{"native":true,"role":"review fixtures"}}
JSON

mkfifo inputs outputs
"$runner" team roster <inputs >outputs &
team_pid=$!
exec 7>inputs 8<outputs
printf '%s\n' '{"to":"parser","text":"start"}' >&7
while IFS= read -r -t 10 line <&8; do
  printf '%s\n' "$line" >> events
  if jq -e '.event == "message" and .to == "native-review"' >/dev/null <<<"$line"; then
    printf '%s\n' '{"sender":"native-review","to":"parser","text":"verified"}' '{"close":true}' >&7
  fi
  if jq -e '.event == "message" and .to == "main" and .text == "done"' >/dev/null <<<"$line"; then break; fi
done
jq -es '[.[] | select(.event == "message") | [.sender,.to,.text]] == [
  ["parser","native-review","verify empty"], ["parser","main","done"]
] and all(.[]; (tostring | contains("Keep this line.") | not))' events >/dev/null
wait "$team_pid"
team_pid=''
exec 7>&- 8<&-

if "$runner" team roster <<< '{"sender":"fixtures","to":"parser","text":"forged"}' > /dev/null 2>err; then exit 1; fi
grep -F 'Invalid host sender' err

jq '.parser.cwd = "missing tree"' roster > invalid-roster
if "$runner" team invalid-roster </dev/null >events 2>err; then exit 1; fi
grep -F 'parser: cannot use working directory' err
[[ ! -s events ]]

# Both providers send more than a pipe buffer before the host closes the team.
cat > claude <<'STUB'
#!/bin/sh
exec jq --unbuffered -c '{type:"result",subtype:"success",result:(.message.content|split("FROM main\n")|last)}'
STUB
jq -nc '("한" * 65000) as $body | ["parser","fixtures"][] | {to:.,text:(. + $body)}' > inputs.jsonl
"$runner" team roster < inputs.jsonl > events
jq -es --slurpfile expected inputs.jsonl '
  [.[]|select(.event=="message" and .to=="main")|{to:.sender,text}]|sort_by(.to) == ($expected|sort_by(.to))
' events >/dev/null

# An abandoned provider tool ignores TERM even after its leader closes stdout.
cat > claude <<'STUB'
#!/bin/sh
sh -c 'trap "" TERM; echo "$$" > tool.pid; exec sleep 20' >/dev/null &
while [ ! -s tool.pid ]; do sleep 0.01; done
exec >&-
exec sleep 20
STUB
printf '%s\n' '{"only":{"preset":"opus","access":"read-only","role":"inspect"}}' > roster
if "$runner" team roster <<< '{"to":"only","text":"start"}' >/dev/null 2>err; then exit 1; fi
grep -F 'only exited unexpectedly' err
tool_pid=$(cat tool.pid)
for ((i=0; i<50; i++)); do
  kill -0 "$tool_pid" 2>/dev/null || break
  sleep 0.05
done
if kill -0 "$tool_pid" 2>/dev/null; then echo "Tool $tool_pid survived shutdown" >&2; exit 1; fi
echo 'go-worker-team: peer messages, native handoff, close and child cleanup passed'
