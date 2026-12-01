# Drop stream deltas before they reach the router. Route only final replies.
if .provider then ["provider", .]
elif .method and has("id") then ["request", {id, method}]
elif has("id") then ["response", {id, result: {thread: {id: .result.thread.id}, turnId: .result.turnId}, error}]
elif .method == "turn/started" then ["started", .params.turn.id]
elif .method == "item/completed" and .params.item.type == "agentMessage"
     and .params.item.phase != "commentary" then ["answer", .params.item.text]
elif .method == "turn/completed" then
  if .params.turn.status == "completed" then ["finished"]
  else ["failed", .params.turn] end
elif .type == "system" and .subtype == "init" then ["session", .session_id]
elif .type == "result" then
  if .subtype == "success" and (.is_error | not) then ["finished", .result]
  else ["failed", (.result // .subtype)] end
else empty end
