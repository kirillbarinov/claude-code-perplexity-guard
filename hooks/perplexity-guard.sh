#!/usr/bin/env bash
# Perplexity Guard v2
# Routes the MAIN agent's web access through the Perplexity MCP.
# Coverage: WebSearch|WebFetch + Bash(curl/wget to a PUBLIC http(s) URL).
# Subagents (Explore, research agents, your custom agents) are passed through
# via the `agent_id` field — their own research tools are left untouched.
# Other MCP servers are NOT covered (by design) — their web fetch keeps working.
#
# Main-vs-subagent is decided by the official top-level `agent_id` field
# (present only inside a subagent call). Parsed with jq (NOT a text grep), so a
# query/URL that merely contains the string "agent_id" can't bypass the guard.
#
# Fallback: if Perplexity is down / API key expired, touch the flag
#   touch "$HOME/.claude/perplexity-guard.disabled"
# and for FALLBACK_TTL seconds the built-in search is temporarily allowed.
#
# Decision log: $HOME/.claude/perplexity-guard.log

LOG="$HOME/.claude/perplexity-guard.log"
FALLBACK_FLAG="$HOME/.claude/perplexity-guard.disabled"
FALLBACK_TTL=600   # seconds — fallback window after the flag is touched

JQ="$(command -v jq 2>/dev/null || true)"

input=$(cat)

log() { printf '%s  %s\n' "$(date '+%FT%T')" "$*" >> "$LOG" 2>/dev/null || true; }
allow() { log "ALLOW $*"; exit 0; }   # empty output = allow the call

# --- extract fields ---
if [ -n "$JQ" ]; then
  tool=$(printf '%s' "$input"  | "$JQ" -r '.tool_name // empty'           2>/dev/null)
  agent=$(printf '%s' "$input" | "$JQ" -r '.agent_id // empty'            2>/dev/null)
  cmd=$(printf '%s' "$input"   | "$JQ" -r '.tool_input.command // empty'  2>/dev/null)
else
  log "WARN jq not found — degraded parse (fail-closed for main agent)"
  tool=$(printf '%s' "$input"  | grep -Eo '"tool_name"[[:space:]]*:[[:space:]]*"[^"]*"' | sed -E 's/.*"([^"]*)"$/\1/')
  agent=$(printf '%s' "$input" | grep -Eo '"agent_id"[[:space:]]*:[[:space:]]*"[^"]+"' | head -1)
  cmd=""
fi

# 1) Subagent -> pass through (don't break Explore / research / custom agents)
if [ -n "$agent" ] && [ "$agent" != "null" ]; then
  allow "subagent ${tool}"
fi

# 2) Fallback window: a fresh flag temporarily re-allows the built-in path
if [ -f "$FALLBACK_FLAG" ]; then
  now=$(date +%s)
  mt=$(stat -f %m "$FALLBACK_FLAG" 2>/dev/null || stat -c %Y "$FALLBACK_FLAG" 2>/dev/null || echo 0)
  if [ $(( now - mt )) -lt "$FALLBACK_TTL" ]; then
    allow "fallback-window ${tool}"
  fi
fi

# 3) Main agent
case "$tool" in
  WebSearch|WebFetch)
    log "DENY main web-search ${tool}"
    cat <<'JSON'
{"hookSpecificOutput":{"hookEventName":"PreToolUse","permissionDecision":"deny","permissionDecisionReason":"Built-in web search is disabled for the main agent. Search via mcp__perplexity-mcp__perplexity_search_web: default model=\"sonar\" (max_tokens 1500); research — one model=\"sonar-pro\", temperature=0, max_tokens 1500-1800; citations only — sonar-pro, max_tokens=400. HARD CAP max_tokens=2000 — never exceed. Freshness: recency=\"day\"/\"week\" for news/prices/releases, else default. Process the result for the question, don't paste it raw. Open a specific URL with `ezycopy <URL>` (or your own fetch tool). If Perplexity is unavailable / key expired — touch $HOME/.claude/perplexity-guard.disabled (10-min fallback window) and retry."}}
JSON
    exit 0
    ;;
  Bash)
    # intercept ONLY curl/wget to a PUBLIC http(s) URL; ezycopy and local/private hosts pass
    if printf '%s' "$cmd" | grep -Eq '(^|[^[:alnum:]_/.-])(curl|wget)([[:space:]]|$)' \
       && ! printf '%s' "$cmd" | grep -Eq '(^|[^[:alnum:]_/.-])ezycopy([[:space:]]|$)'; then
      urls=$(printf '%s' "$cmd" | grep -Eoi "https?://[^[:space:]\"']+" 2>/dev/null || true)
      public=$(printf '%s' "$urls" | grep -Eiv '://(localhost|127\.|0\.0\.0\.0|\[?::1\]?|10\.|192\.168\.|172\.(1[6-9]|2[0-9]|3[01])\.)' 2>/dev/null || true)
      if [ -n "$public" ]; then
        log "DENY main bash web-fetch"
        cat <<'JSON'
{"hookSpecificOutput":{"hookEventName":"PreToolUse","permissionDecision":"deny","permissionDecisionReason":"Direct web fetch via curl/wget is disabled for the main agent (it bypasses Perplexity). Search — mcp__perplexity-mcp__perplexity_search_web (model=\"sonar\"). Open a specific public page — `ezycopy <URL>` (or your own fetch tool). Local/private hosts (localhost, 127.x, 10.x, 192.168.x, 172.16-31.x) and non-curl tools are not blocked — this is a public URL, use Perplexity or ezycopy."}}
JSON
        exit 0
      fi
    fi
    allow "bash-ok"
    ;;
  *)
    allow "other ${tool}"
    ;;
esac
