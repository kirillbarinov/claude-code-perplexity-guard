# Perplexity — the only web-search channel (main agent)

Any web search MUST go through `mcp__perplexity-mcp__perplexity_search_web`.
Do not use the built-in `WebSearch`. Do not answer "from memory" when the
question needs data from the internet (facts, fresh data, niche technical
details) — search Perplexity first.

**Model choice (save money — default to `sonar`):**
- Direct fact / single question → `model="sonar"`, `max_tokens=1500`
- 2–3 angles / follow-ups → several `sonar` calls (NOT pro), `max_tokens=1500` each
- Research (many sources + synthesis + citations) → one `model="sonar-pro"`, `max_tokens=1200`, `temperature=0`
- Citation harvesting only → `model="sonar-pro"`, `max_tokens=400`, `temperature=0`

**Cost rules:**
- Don't reach for `sonar-pro` without reason — its output is ~15× pricier than
  `sonar` ($15 vs $1 per 1M tokens).
- Don't spray 5+ `sonar` calls on one question — at that point one `sonar-pro`
  is cheaper and cleaner (fewer per-request fees, less context bloat).
- There is no hard generation cap on these models — you set the output budget via
  `max_tokens`, so keep it low. Context windows: `sonar` 128K, `sonar-pro` 200K
  (input + output combined).

**Always process and summarize the Perplexity result for the question — never
paste the raw output.**

> Enforcement: the `perplexity-guard.sh` hook (`PreToolUse` on `WebSearch|WebFetch`)
> hard-blocks built-in web search for the main agent and redirects to Perplexity.
> Subagents are passed through via the `agent_id` field, so their research tools
> are untouched.
