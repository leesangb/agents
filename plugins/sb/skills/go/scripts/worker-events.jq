# Drop stream deltas before they reach the router. Route only final replies.
if .provider then ["provider", .]
elif .method and has("id") then ["request", {id, method}, .params.threadId]
elif has("id") then ["response", {id, result: {cwd: .result.cwd, serviceTier: .result.serviceTier, thread: {id: .result.thread.id}, turnId: .result.turnId}, error}]
elif .method == "turn/started" then ["started", .params.turn.id, .params.threadId]
elif .method == "item/completed" and .params.item.type == "agentMessage"
     and .params.item.phase != "commentary" then ["answer", .params.item.text, .params.threadId]
elif .method == "turn/completed" then
  if .params.turn.status == "completed" then ["finished", null, .params.threadId]
  else ["failed", .params.turn, .params.threadId] end
elif .type == "system" and .subtype == "init" then ["session", .session_id]
elif .type == "result" then
  if .subtype == "success" and (.is_error | not) then ["finished", .result]
  else ["failed", (.result // .subtype)] end
else empty end
