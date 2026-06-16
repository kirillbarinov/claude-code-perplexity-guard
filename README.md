# claude-code-perplexity-guard

Force **Claude Code's main agent** to route *all* web search through the
[Perplexity](https://www.perplexity.ai/) MCP — **without breaking subagents**.

A `PreToolUse` hook hard-blocks the built-in `WebSearch`/`WebFetch` for the main
agent and tells the model to use Perplexity instead. Subagents (Explore, research
agents, your custom agents) are detected and passed through, so their own
research tools keep working.

## ⚡ Quick start — let Claude Code set it up for you

You don't need to follow the steps manually. Just paste this into **Claude Code**
and it will clone, install, and walk you through the whole configuration:

```text
Clone https://github.com/kirillbarinov/claude-code-perplexity-guard, read its
README, and set it up for me end to end:
1. copy hooks/perplexity-guard.sh into ~/.claude/hooks and chmod +x it;
2. append the PreToolUse object from settings.snippet.json to my
   ~/.claude/settings.json WITHOUT breaking the existing hooks array;
3. append CLAUDE.snippet.md to my ~/.claude/CLAUDE.md;
4. walk me through configuring a `perplexity-mcp` MCP server — ask me for my
   Perplexity API key, don't hardcode it;
5. run the verify commands from the README and show me the output;
6. remind me to restart Claude Code so the hook loads.
Ask me before editing any of my existing config files.
```

Prefer to do it by hand? Follow [Install](#install) below.

## Why

- **One search engine, by force.** A `CLAUDE.md` rule asking "please use Perplexity"
  is a suggestion the model can skip. A hook is enforcement — the built-in search
  literally returns `deny`.
- **Cheaper, fresher answers.** Perplexity `sonar` is cheap and current; reserve
  `sonar-pro` for research that needs citations.
- **Subagents stay intact.** A blanket `permissions.deny` on `WebSearch` would also
  kill every research subagent (most have no Perplexity access). This hook only
  hits the main thread.

## How it works

Claude Code's `PreToolUse` hook input includes an official `agent_id` field that is
**present only when the hook fires inside a subagent call**
([hooks reference](https://code.claude.com/docs/en/hooks)). The guard uses it:

| Where the call comes from | `agent_id` | Action |
| --- | --- | --- |
| Main agent (you) | absent | **`deny`** + redirect to Perplexity |
| Any subagent | present | **pass through** (untouched) |

```
WebSearch / WebFetch
        │
   PreToolUse hook ── agent_id present? ──► yes ──► allow (subagent research)
        │
        └──────────────────────────────── no ───► deny → "use Perplexity MCP"
```

## Install

### 1. Configure a Perplexity MCP server named `perplexity-mcp`

This exposes the `perplexity_search_web` tool as `mcp__perplexity-mcp__perplexity_search_web`,
which is what the hook redirects to. Add to your `~/.claude.json` / `.mcp.json`:

```json
{
  "mcpServers": {
    "perplexity-mcp": {
      "command": "npx",
      "args": ["-y", "@jschuller/perplexity-mcp"],
      "env": {
        "PERPLEXITY_API_KEY": "your_perplexity_api_key_here"
      }
    }
  }
}
```

> Get an API key at <https://www.perplexity.ai/settings/api>. Other Perplexity MCP
> packages work too — just make sure the **server name is `perplexity-mcp`** and it
> exposes **`perplexity_search_web`**, so the tool id matches the hook's redirect.

### 2. Install the hook

```bash
git clone https://github.com/kirillbarinov/claude-code-perplexity-guard.git
cd claude-code-perplexity-guard
./install.sh
```

`install.sh` copies the hook to `~/.claude/hooks/` and prints the two manual steps
below (it does **not** edit your `settings.json`/`CLAUDE.md` for you — on purpose).

### 3. Register the hook in `~/.claude/settings.json`

Merge [`settings.snippet.json`](settings.snippet.json) — append the object to your
existing `hooks.PreToolUse` array (don't replace it):

```json
{
  "matcher": "WebSearch|WebFetch",
  "hooks": [
    { "type": "command", "command": "bash \"$HOME/.claude/hooks/perplexity-guard.sh\"", "timeout": 5 }
  ]
}
```

### 4. (Recommended) Add the routing rule to `CLAUDE.md`

Append [`CLAUDE.snippet.md`](CLAUDE.snippet.md) to your `~/.claude/CLAUDE.md`. The hook
enforces *that* search goes through Perplexity; the rule tells the model *how*
(which model, process the result, don't answer from memory).

### 5. Restart Claude Code

Hooks load at session start — restart or `/clear` for it to take effect.

## Model guidance — default to `sonar`, escalate only for research

Model choice is a judgment call, so it lives in the `CLAUDE.md` rule (not the hook).
The hook only enforces *that* search goes through Perplexity.

| Use case | Model | `max_tokens` | Notes |
| --- | --- | --- | --- |
| Direct fact / single question | `sonar` | 1500 | cheap, fast, current |
| 2–3 angles / follow-ups | several `sonar` | 1500 each | still cheaper than one pro |
| Research: many sources + synthesis | one `sonar-pro` | 1200 | `temperature=0`; ~3–6× a sonar call |
| Citation harvesting only | `sonar-pro` | 400 | `temperature=0` |

**Cost rules**

- `sonar-pro` output is **~15× pricier** than `sonar` ($15 vs $1 per 1M tokens) — don't
  use it without a reason.
- Don't spray **5+ `sonar`** calls on one question; at that point one `sonar-pro` is
  cheaper and cleaner.
- **There is no hard output cap** on these models — you set the budget via `max_tokens`,
  so keep it low. Context windows: `sonar` **128K**, `sonar-pro` **200K** (input + output).

## Verify

```bash
# main agent → deny
echo '{"hook_event_name":"PreToolUse","tool_name":"WebSearch"}' \
  | bash ~/.claude/hooks/perplexity-guard.sh
# → {"hookSpecificOutput":{ ... "permissionDecision":"deny" ... }}

# subagent → pass through (empty output)
echo '{"hook_event_name":"PreToolUse","agent_id":"agent-x","tool_name":"WebSearch"}' \
  | bash ~/.claude/hooks/perplexity-guard.sh
# → (no output)
```

## License

[MIT](LICENSE)
