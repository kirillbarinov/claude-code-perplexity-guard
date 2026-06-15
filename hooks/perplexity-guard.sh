#!/usr/bin/env bash
# Perplexity Guard
# Routes the MAIN Claude Code agent's web search through the Perplexity MCP.
# Subagents (Explore, research agents, custom subagents, etc.) are left alone —
# they keep their own research tools (firecrawl/exa/WebSearch) and usually have
# no access to the Perplexity MCP.
#
# Main-agent vs subagent is told apart by the official PreToolUse input field
# `agent_id` (see Claude Code hooks reference):
#   present -> hook fired inside a subagent -> pass through (don't touch it);
#   absent  -> main thread -> deny + redirect to Perplexity.

input=$(cat)

# agent_id appears in the JSON only inside a subagent
if printf '%s' "$input" | grep -Eq '"agent_id"[[:space:]]*:[[:space:]]*"[^"]'; then
  exit 0
fi

cat <<'JSON'
{"hookSpecificOutput":{"hookEventName":"PreToolUse","permissionDecision":"deny","permissionDecisionReason":"Built-in web search is disabled for the main agent. Search via mcp__perplexity-mcp__perplexity_search_web (model=\"sonar\"; for research use model=\"sonar-pro\", temperature=0) and process the result for the question instead of pasting raw output. To open a specific URL, fetch it your own way (e.g. a fetch tool or CLI)."}}
JSON
exit 0
