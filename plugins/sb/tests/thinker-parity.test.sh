#!/bin/sh
set -eu

plugin_root=$(CDPATH= cd -- "$(dirname -- "$0")/.." && pwd)
for role in thinker go-worker go-comment-reviewer; do
  codex_profile="$plugin_root/assets/agents/sb-$role.toml"
  claude_agent="$plugin_root/agents/$role.md"

  codex_body=$(awk '/^developer_instructions = """$/{inside=1; next} /^"""$/{inside=0} inside' "$codex_profile")
  claude_body=$(awk 'separators>=2{print} /^---$/{separators++}' "$claude_agent" | sed '1{/^$/d;}')

  if [ -z "$codex_body" ] || [ "$codex_body" != "$claude_body" ]; then
    printf '%s\n' "agent-parity: invalid or differing instructions for $role" >&2
    exit 1
  fi
done
printf '%s\n' 'agent-parity: ok'
