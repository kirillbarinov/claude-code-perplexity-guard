# Perplexity — the only web-search channel (main agent)

Any web search MUST go through `mcp__perplexity-mcp__perplexity_search_web`.
Do not use the built-in `WebSearch`. Do not answer "from memory" when the
question needs data from the internet (facts, fresh data, niche technical
details) — search Perplexity first.

**Model:**
- Normal search / Q&A → `model="sonar"`, `max_tokens=2000`
- Research (need citations/sources) → `model="sonar-pro"`, `max_tokens=400`, `temperature=0`

**Always process and summarize the Perplexity result for the question — never
paste the raw output.**

> Enforcement: the `perplexity-guard.sh` hook (`PreToolUse` on `WebSearch|WebFetch`)
> hard-blocks built-in web search for the main agent and redirects to Perplexity.
> Subagents are passed through via the `agent_id` field, so their research tools
> are untouched.
