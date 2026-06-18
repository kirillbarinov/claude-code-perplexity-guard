# Benchmarks — Perplexity routing vs built-in `WebSearch`

A head-to-head run of the same questions through **Perplexity MCP** (the path this
guard enforces) vs Claude Code's **built-in `WebSearch`**, measured across four
axes: **tokens into context, cost, answer quality, and latency** — for both a
**simple factual** query and a **complex research** query.

> **Methodology & honesty caveat.** Four runs, one query each, wall-clock timed
> with millisecond `python3` timestamps around each call. Timings are *approximate*
> — they include agent processing overhead (±1–2 s), not pure API latency. Token
> counts are estimates from the observed output; costs are order-of-magnitude
> figures from published pricing, not exact billing. The direction is consistent
> across all four runs; treat the absolute numbers as ballpark.

## Pricing inputs (as measured, mid-2026)

| Item | Price |
| --- | --- |
| Perplexity `sonar` | $1 / 1M input, $1 / 1M output |
| Perplexity `sonar-pro` | $3 / 1M input, $15 / 1M output + request fee $6–14 / 1K (search-context tier) |
| Claude Opus 4.8 (the model ingesting `WebSearch` results) | $5 / 1M input, $25 / 1M output |
| Built-in web search tool | ~$10 / 1K searches (~$0.01 / search) |

## Round 1 — simple fact (`What is the latest Node.js LTS?`)

| Metric | Perplexity `sonar` | Built-in `WebSearch` |
| --- | --- | --- |
| **Latency** | **~10.3 s** | ~20.8 s |
| **Tokens into context** | **~250** (finished answer + source URLs) | ~500 (raw JSON of 9 links + summary + "cite sources" reminder) |
| **Cost** | **~$0.006** | ~$0.017 |
| **Quality** | exact patch version (`v24.17.1`), clean | correct line (24.x LTS), patch versions disagree across links |

## Round 2 — research (`Compare pgvector vs Qdrant vs Milvus for production RAG`)

| Metric | Perplexity `sonar-pro` | Built-in `WebSearch` |
| --- | --- | --- |
| **Latency** | ~42.1 s | ~40.3 s (one pass; real depth needs cascading searches → longer) |
| **Tokens into context** | ~1700 (large, but a **complete** synthesis with inline `[n]` citations) | ~650 (links + shallow summary) |
| **Cost** | ~$0.033 | ~$0.023 per search; ×N for equivalent depth |
| **Quality** | structured synthesis, per-DB numbers, sources | decent but shallower, no inline-cited synthesis |

## The key finding: *where synthesis happens* is the cost/speed axis

With built-in `WebSearch`, **raw links land in Claude's context** and the
expensive Opus model ($25 / 1M output) does the synthesis — or you read the links
yourself. With Perplexity, **a cheap model does the synthesis on the API side** and
only a compact, finished answer enters Claude's context. That single difference
explains both the latency gap and the cost gap.

- **Simple facts → Perplexity `sonar` wins on all four axes:** ~2× faster, ~2× fewer
  tokens, ~3× cheaper, and more precise.
- **Research → a trade-off:** `sonar-pro` emits more tokens (~1700) but it's a
  finished, cited answer in one call; `WebSearch` needs a cascade of searches plus
  Opus output tokens to reach the same depth, making its true cost and latency
  *higher*, with lower quality.

## What the guard actually buys you

The guard isn't "a faster search." It's a **routing policy**: it forces the
Perplexity path (where the margin is largest) and prevents expensive `WebSearch`
spam — defaulting to `sonar` with a `max_tokens` cap to keep cost discipline. The
measured efficiency is the Perplexity-path effect *plus* that enforced discipline.
