#!/bin/bash
# Bash 3.2 is sufficient, including on macOS.
set -eo pipefail
umask 077
scripts=$(cd -- "$(dirname -- "$0")" && pwd)
die() { printf '%s\n' "$*" >&2; exit 1; }
command -v jq >/dev/null || die "run-worker team requires jq"
roster=$(jq -ces '
  def valid: type == "object" and length > 0 and all(to_entries[];
    (.key != "main" and (.key | test("^[a-z][a-z0-9_-]{0,47}$"))) and
    (.value.role | type == "string" and test("\\S")) and
    ((.value | has("cwd") | not) or (.value.native != true and
      (.value.cwd | type == "string" and length > 0 and (test("[[:cntrl:]]") | not)))) and
    (.value.native == true or ((.value.preset|type) == "string" and
      (.value.access == "workspace-write" or .value.access == "read-only") and
      (.value.session == null or (.value.session | type == "string" and
        test("^[0-9a-f]{8}(-[0-9a-f]{4}){3}-[0-9a-f]{12}$"))))));
  if length != 1 or (.[0]|valid|not) then error("Invalid worker roster") else .[0] end |
  [.[]|select(.native != true)|.session // empty] as $ids |
  if ($ids|unique|length) != ($ids|length) then error("Duplicate worker session") else . end
' -- "$1")
work=$(mktemp -d)
groups=()
cleanup() {
  local pid attempt alive
  set +m
  trap - EXIT INT TERM HUP PIPE
  for pid in "${groups[@]}"; do kill -TERM -- "-$pid" 2>/dev/null || :; done
  for ((attempt=0; attempt<30; attempt++)); do
    alive=false
    for pid in "${groups[@]}"; do
      if kill -0 -- "-$pid" 2>/dev/null; then alive=true; break; fi
    done
    "$alive" || break
    sleep 0.1
  done
  for pid in "${groups[@]}"; do kill -KILL -- "-$pid" 2>/dev/null || :; done
  wait 2>/dev/null || :
  rm -rf -- "$work"
}
trap 'cleanup 2>/dev/null' EXIT
trap 'exit 130' INT
trap 'exit 143' TERM HUP
trap 'exit 1' PIPE

# Only short file names share the notification pipe. Arbitrarily long JSON lines
# from simultaneous writers stay separate, and are removed after dispatch.
mkfifo "$work/events"
exec 3<>"$work/events"
publish() {
  local src=$1 seq=0 line
  while IFS= read -r line || [[ -n $line ]]; do
    printf '%s\n' "$line" > "$work/$src.$seq"
    printf '%s %d\n' "$src" "$seq" >&3
    seq=$((seq+1))
  done
  printf '%s eof\n' "$src" >&3
}

names=(main)
providers=(host)
codex_source=0
starting=0 active=0 steering=0 serial=2 hops=0 closing=false
# Each transport owns a process group. All Codex workers use the same transport.
set -m
while IFS= read -r name; do
  i=${#names[@]}
  names[i]=$name
  spec=$(jq -c --arg n "$name" '.[$n]' <<<"$roster")
  if jq -e '.native == true' >/dev/null <<<"$spec"; then providers[i]=native; continue; fi
  directory=$(jq -r '.cwd // "."' <<<"$spec")
  [[ $directory == /* ]] || directory="$PWD/$directory"
  directories[i]=$(cd -P -- "$directory" && pwd -P) || die "$name: cannot use working directory $directory"
  access[i]=$(jq -r .access <<<"$spec")
  sessions[i]=$(jq -r '.session // ""' <<<"$spec")
  preset=$(jq -r .preset <<<"$spec")
  args=("$preset" "${access[i]}" --team-stream)
  if [[ -n ${sessions[i]} ]]; then args+=(--resume "${sessions[i]}"); fi
  mkdir "$work/w$i"
  f="$work/w$i"
  settings=$("$scripts/run-worker" "$preset" "${access[i]}" --team-settings)
  providers[i]=$(jq -r .provider <<<"$settings")
  jq -r --arg n "$name" --arg rules "$2" '
    $rules + "\n\nYou are " + $n + ". Your assignment and ownership: " + .[$n].role +
    "\nCoordinator: main. Available peers: " + (keys_unsorted - [$n] | tojson) +
    ". Start your final reply with TO <name>: followed by your message. Address one teammate per turn. " +
    "Send results, scope decisions and blockers to main. Only main can change assignments."
  ' <<<"$roster" > "$f/intro"
  queued[i]=0 consumed[i]=0 busy[i]=0
  starting=$((starting+1))
  if [[ ${providers[i]} == codex ]]; then
    printf '%s\n' "$settings" > "$f/settings"
    if ((codex_source)); then fds[i]=${fds[codex_source]}; continue; fi
    codex_source=$i
    command=(codex app-server)
  else
    command=("$scripts/run-worker" "${args[@]}")
  fi
  mkfifo "$f/in"
  (
    set +m
    (
      if [[ ${providers[i]} == claude ]]; then cd -- "${directories[i]}" || exit 1; fi
      exec "${command[@]}"
    ) <"$f/in" 3>&- |
      jq --unbuffered -c -f "$scripts/worker-events.jq" 3>&- | publish "$i"
  ) &
  groups+=("$!")
  # Bash 3 has no {var}>file syntax. Only the internally assigned integer enters eval.
  fd=$((10+i))
  fds[i]=$fd
  eval 'exec '"$fd"'>"$f/in"'
done < <(jq -r 'keys_unsorted[]' <<<"$roster")
((starting > 0)) || die "A CLI team requires a CLI worker"

ready_worker() {
  starting=$((starting-1))
  if ((starting == 0)); then
    jq -c '{event:"ready",workers:keys_unsorted}' <<<"$roster"
    publish 0 <&4 &
    groups+=("$!")
  fi
}
exec 4<&0
if ((codex_source)); then
  printf '%s\n' '{"id":1,"method":"initialize","params":{"clientInfo":{"name":"sb-go","version":"1"}}}' >&"${fds[codex_source]}"
fi

# Worker indexes and payloads are local to the current dispatch.
send_next() {
  local i=$1 f="$work/w$1" fd=${fds[$1]} payload
  if ((busy[i] || consumed[i] == queued[i])); then return; fi
  payload="$f/q${consumed[i]}"
  consumed[i]=$((consumed[i]+1))
  busy[i]=1
  active=$((active+1))
  if [[ ${providers[i]} == claude ]]; then
    jq -c '{type:"user",message:{role:"user",content:.}}' "$payload" >&"$fd"
  else
    serial=$((serial+1))
    owners[serial]=$i
    jq -c --arg s "${sessions[i]}" --argjson id "$serial" '
      {id:$id,method:"turn/start",params:{threadId:$s,input:[{type:"text",text:.}]}}
    ' "$payload" >&"$fd"
  fi
  rm -- "$payload"
}

route() {
  local sender=$1 to=$2 msg=$3 steer=${4:-false} i f reason="" payload
  for ((i=0; i<${#names[@]}; i++)); do [[ ${names[i]} != "$to" ]] || break; done
  if [[ $sender == "$to" ]] || ((i == ${#names[@]})); then
    reason="Unknown recipient or self-address"
  elif [[ $sender != main && $to != main ]]; then
    if ((hops >= 12)); then reason="Peer exchange limit; main must intervene"; else hops=$((hops+1)); fi
  fi
  if [[ -n $reason ]]; then
    jq -nc --arg s "$sender" --arg t "$to" --arg e "$reason" \
      '{event:"undelivered",sender:$s,to:$t,error:$e}'
    return
  fi
  if [[ ${providers[i]} == host || ${providers[i]} == native ]]; then
    jq -c --arg s "$sender" --arg t "$to" '{event:"message",sender:$s,to:$t,text:.}' <<<"$msg"
    return
  fi
  f="$work/w$i"
  local fd=${fds[i]}
  payload=$(jq -c --arg s "$sender" '"FROM " + $s + "\n" + .' <<<"$msg")
  if [[ -f $f/intro ]]; then
    payload=$(jq -c --rawfile intro "$f/intro" '$intro + "\n" + .' <<<"$payload")
    rm -- "$f/intro"
  fi
  if [[ $steer == true && -n ${turns[i]} ]]; then
    serial=$((serial+1))
    owners[serial]=$i
    printf '%s\n' "$msg" > "$f/steer$serial"
    steering=$((steering+1))
    jq -c --argjson id "$serial" --arg s "${sessions[i]}" --arg t "${turns[i]}" '
      {id:$id,method:"turn/steer",params:{threadId:$s,expectedTurnId:$t,input:[{type:"text",text:.}]}}
    ' <<<"$payload" >&"$fd"
  else
    printf '%s\n' "$payload" > "$f/q${queued[i]}"
    queued[i]=$((queued[i]+1))
    send_next "$i"
  fi
}

record_session() {
  local id=$1
  [[ -n $id && $id != null ]] || die "$name returned an empty session ID"
  [[ -z ${sessions[i]} || ${sessions[i]} == "$id" ]] || die "$name resumed a different session"
  sessions[i]=$id
  jq -nc --arg w "$name" --arg s "$id" '{event:"session",worker:$w,session:$s}'
}

while ! "$closing" || ((active || steering)); do
  read -r i seq <&3
  name=${names[i]}
  if [[ $seq == eof ]]; then
    ((i == 0)) || die "$name exited unexpectedly"
    closing=true
    continue
  fi
  file="$work/$i.$seq"
  IFS= read -r line < "$file"
  rm -- "$file"
  if ((i == 0)); then
    if "$closing"; then continue; fi
    if jq -e '. == {close:true}' >/dev/null <<<"$line"; then closing=true; continue; fi
    jq -e '(.to|type) == "string" and (.text|type == "string" and test("\\S")) and
      ((.sender // "main")|type == "string" and test("^[a-z][a-z0-9_-]{0,47}$"))' >/dev/null <<<"$line" ||
      die "Expected an addressed message with nonempty text"
    sender=$(jq -r '.sender // "main"' <<<"$line")
    if [[ $sender == main ]]; then hops=0
    elif ! jq -e --arg s "$sender" '.[$s].native == true' >/dev/null <<<"$roster"; then die "Invalid host sender: $sender"; fi
    route "$sender" "$(jq -r .to <<<"$line")" "$(jq -c .text <<<"$line")" "$(jq -r --arg s "$sender" '$s == "main" and .steer == true' <<<"$line")"
    continue
  fi

  kind=$(jq -r '.[0]' <<<"$line")
  if ((i == codex_source)); then
    if [[ $kind == response ]]; then
      id=$(jq -er '.[1].id | numbers' <<<"$line")
      if [[ $id != 1 ]]; then
        i=${owners[id]:?unexpected Codex response}
        unset 'owners[id]'
      fi
    else
      thread=$(jq -r '.[2] // empty' <<<"$line")
      if [[ -n $thread ]]; then
        for ((i=1; i<${#names[@]}; i++)); do
          [[ ${providers[i]} == codex && ${sessions[i]} == "$thread" ]] && break
        done
        ((i < ${#names[@]})) || die "Unexpected Codex thread in $kind"
      elif [[ $kind != request ]]; then die "Missing Codex thread in $kind"; fi
    fi
    name=${names[i]}
  fi
  f="$work/w$i"
  fd=${fds[i]}
  case "$kind" in
    provider) ready_worker ;;
    response)
      if [[ $id =~ ^[0-9]+$ && -f $f/steer$id ]]; then
        jq -c --arg w "$name" --slurpfile msg "$f/steer$id" '.[1] |
          if .error then {event:"undelivered",worker:$w,text:$msg[0],error}
          else {event:"steered",worker:$w,turn:.result.turnId} end' <<<"$line"
        rm -- "$f/steer$id"
        steering=$((steering-1))
      elif jq -e '.[1].error' >/dev/null <<<"$line"; then die "$name: $line"
      elif [[ $id == 1 ]]; then
        printf '%s\n' '{"method":"initialized"}' >&"$fd"
        for ((w=1; w<${#names[@]}; w++)); do
          [[ ${providers[w]} == codex ]] || continue
          serial=$((serial+1))
          owners[serial]=$w
          opening[w]=$serial
          jq -c --argjson id "$serial" --arg cwd "${directories[w]}" --arg a "${access[w]}" --arg s "${sessions[w]}" '
            {id:$id,method:"thread/start",params:{model,serviceTier,cwd:$cwd,sandbox:$a,
              approvalPolicy:"never",config:{model_reasoning_effort:"high"}}} |
            if $s != "" then .method="thread/resume" | del(.params.cwd) | .params.threadId=$s else . end' "$work/w$w/settings" >&"$fd"
        done
      elif [[ $id == "${opening[i]}" ]]; then
        jq -e --slurpfile spec "$f/settings" '.[1].result.serviceTier == $spec[0].serviceTier' >/dev/null <<<"$line" ||
          die "$name did not receive its requested service tier"
        opened_cwd=$(jq -r '.[1].result.cwd // empty' <<<"$line")
        [[ $opened_cwd -ef ${directories[i]} ]] ||
          die "$name did not open in its assigned working directory: ${directories[i]}"
        record_session "$(jq -r '.[1].result.thread.id' <<<"$line")"
        ready_worker
      fi ;;
    request)
      jq -c '.[1] | {id,error:{code:-32601,message:"Unsupported worker request"}}' <<<"$line" >&"$fd"
      jq -c --arg w "$name" '{event:"request_declined",method:.[1].method} +
        (if .[2] then {worker:$w} else {} end)' <<<"$line" ;;
    session) record_session "$(jq -r '.[1]' <<<"$line")" ;;
    started)
      turns[i]=$(jq -r '.[1]' <<<"$line")
      jq -c --arg w "$name" '{event:"started",worker:$w,turn:.[1]}' <<<"$line" ;;
    answer) jq -c '.[1]' <<<"$line" > "$f/answer" ;;
    failed) die "$name: $line" ;;
    finished)
      busy[i]=0 turns[i]=''
      active=$((active-1))
      if [[ ${providers[i]} == claude ]]; then answer=$(jq -c '.[1]' <<<"$line")
      elif [[ -f $f/answer ]]; then answer=$(cat "$f/answer"); rm -- "$f/answer"
      else answer='""'; fi
      address='^TO (?<to>[a-z][a-z0-9_-]{0,47}):[ \t]?'
      to=$(jq -r --arg re "$address" '[capture($re).to][0] // "main"' <<<"$answer")
      route "$name" "$to" "$(jq -c --arg re "$address" 'sub($re;"")' <<<"$answer")"
      send_next "$i" ;;
  esac
done
