#!/bin/bash
set -eo pipefail
runner=$(cd "$(dirname "$0")/../skills/go/scripts" && pwd)/run-worker
scratch=$(mktemp -d)
trap 'rm -rf -- "$scratch"' EXIT
cd -P "$scratch"
mkdir "fast tree" "ultra tree"
export PATH="$scratch:$PATH"

# Respond out of order on a single connection. The second worker resumes an existing thread.
cat > codex <<'SERVER'
#!/bin/bash
set -eo pipefail
[[ $1 == app-server ]]
mkdir one-server || exit 1
while IFS= read -r -t 10 msg; do
  method=$(jq -r .method <<<"$msg")
  id=$(jq -r .id <<<"$msg")
  case "$method" in
    initialize) printf '{"id":%s,"result":{}}\n' "$id" ;;
    initialized) printf '%s\n' '{"id":42,"method":"server/test","params":{}}' ;;
    thread/start)
      jq -e '.params | .model=="gpt-6.2-sol" and .serviceTier=="priority" and .sandbox=="read-only" and .cwd==(env.PWD + "/fast tree")' <<<"$msg" >/dev/null
      fast_id=$id ;;
    thread/resume)
      jq -e '.params | .model=="gpt-6.2-sol" and .serviceTier=="ultrafast" and .sandbox=="workspace-write" and (has("cwd")|not)' <<<"$msg" >/dev/null
      existing=$(jq -r .params.threadId <<<"$msg")
      printf '{"id":%s,"result":{"thread":{"id":"%s"},"serviceTier":"ultrafast","cwd":"%s/ultra tree"}}\n' "$id" "$existing" "$PWD"
      printf '{"id":%s,"result":{"thread":{"id":"fresh"},"serviceTier":"priority","cwd":"%s/fast tree"}}\n' "$fast_id" "$PWD" ;;
    turn/start)
      thread=$(jq -r .params.threadId <<<"$msg")
      printf '{"id":%s,"result":{}}\n' "$id"
      if [[ $thread == fresh ]]; then
        jq -e '.params.input[0].text | endswith("first assignment")' <<<"$msg" >/dev/null
      else
        [[ $thread == "$existing" ]]
        jq -e '.params.input[0].text | endswith("second assignment")' <<<"$msg" >/dev/null
        for target in "$existing" fresh; do
          jq -nc --arg t "$target" '{method:"item/completed",params:{threadId:$t,item:{type:"agentMessage",text:("TO main: "+$t)}}}'
        done
        for target in fresh "$existing"; do
          jq -nc --arg t "$target" '{method:"turn/completed",params:{threadId:$t,turn:{status:"completed"}}}'
        done
      fi ;;
  esac
done
SERVER
chmod +x codex
session=2de7b6e4-124b-4971-8fea-0e31439d2801
jq -n --arg s "$session" '{
  fast:{preset:"solf",access:"read-only",role:"inspect",cwd:"fast tree"},
  ultra:{preset:"solu",access:"workspace-write",role:"implement",cwd:"ultra tree",session:$s}
}' > roster
printf '%s\n' '{"to":"fast","text":"first assignment"}' '{"to":"ultra","text":"second assignment"}' |
  "$runner" team roster > events
jq -es --arg s "$session" '
  ([.[]|select(.event=="request_declined")] == [{event:"request_declined",method:"server/test"}]) and
  ([.[]|select(.event=="session")|[.worker,.session]]|sort) == [["fast","fresh"],["ultra",$s]] and
  ([.[]|select(.event=="message")|[.sender,.to,.text]]|sort) == [["fast","main","fresh"],["ultra","main",$s]]
' events >/dev/null
echo 'go-codex-threads: one server, independent presets and interleaved replies passed'
