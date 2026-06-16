# Perplexity — the only web-search channel (main agent)

Any web search MUST go through `mcp__perplexity-mcp__perplexity_search_web`.
Do not use the built-in `WebSearch`/`WebFetch`; do not `curl`/`wget` a public URL
directly either (the guard blocks it). Do not answer "from memory" when the
question needs data from the internet (facts, fresh data, niche technical
details) — search Perplexity first.

**Model choice (save money — default to `sonar`):**
- Direct fact / single question → `model="sonar"`, `max_tokens=1500`
- 2–3 angles / follow-ups → several `sonar` calls (NOT pro), `max_tokens=1500` each
- Research (many sources + synthesis + citations) → one `model="sonar-pro"`, `max_tokens=1500–1800`, `temperature=0`
- Citation harvesting only → `model="sonar-pro"`, `max_tokens=400`, `temperature=0`

**Freshness (`recency`, default `month`):**
- News / prices / releases / "right now" → `recency="day"` or `"week"`.
- Stable facts, docs, how-it-works → default `month` is fine.
- Historical / archival → `recency="year"`.

**Cost rules:**
- Don't reach for `sonar-pro` without reason — its output is ~15× pricier than
  `sonar` ($15 vs $1 per 1M tokens).
- Don't spray 5+ `sonar` calls on one question — at that point one `sonar-pro`
  is cheaper and cleaner (fewer per-request fees, less context bloat).
- `max_tokens` is a **cap** (a guard against truncation/runaway), not a requested
  length — you pay for what's actually generated. Keep it generous on cheap `sonar`
  (~1500), moderate on pricey `sonar-pro`. The models' technical max is **8192**;
  **our hard cap is `max_tokens=2000` — never exceed it**. Context windows:
  `sonar` 128K, `sonar-pro` 200K.

**Subagents:** the guard does NOT touch them (they keep their own research tools).
But subagents you spawn yourself for research won't inherit this economy — tell
them in the prompt to keep web search and output tight.

**Always process and summarize the Perplexity result for the question — never
paste the raw output.**

Open a specific public URL with `ezycopy <URL>` (or your own fetch tool), not
Perplexity. Local/private hosts (localhost, 127.x, 10.x, 192.168.x, 172.16–31.x)
are not blocked for `curl`.

**If Perplexity is unavailable / the API key expired:**
`touch ~/.claude/perplexity-guard.disabled` opens a 10-min window where built-in
search is temporarily allowed (fallback). Delete the flag once Perplexity is back.

> Enforcement: the `perplexity-guard.sh` hook (`PreToolUse` on `WebSearch|WebFetch`
> and `Bash`) blocks built-in web search and public `curl`/`wget` for the main
> agent and redirects to Perplexity. Subagents are passed through via the top-level
> `agent_id` field (parsed with `jq`, not a text grep — so a query containing the
> string "agent_id" can't bypass it). Decisions are logged to
> `~/.claude/perplexity-guard.log`. Other MCP servers are not covered — their web
> fetch is left untouched.
