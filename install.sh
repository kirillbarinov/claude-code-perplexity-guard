#!/usr/bin/env bash
# Installer for claude-code-perplexity-guard.
# Copies the hook into ~/.claude/hooks and prints the remaining manual steps.
set -euo pipefail

SRC_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
DEST_DIR="$HOME/.claude/hooks"

mkdir -p "$DEST_DIR"
cp "$SRC_DIR/hooks/perplexity-guard.sh" "$DEST_DIR/perplexity-guard.sh"
chmod +x "$DEST_DIR/perplexity-guard.sh"

echo "✓ Installed hook -> $DEST_DIR/perplexity-guard.sh"
echo
echo "Next, two manual steps (kept manual on purpose — we don't edit your settings/CLAUDE.md for you):"
echo
echo "  1) Merge settings.snippet.json into ~/.claude/settings.json"
echo "     (append the PreToolUse object to your existing hooks.PreToolUse array)."
echo
echo "  2) Append CLAUDE.snippet.md into your ~/.claude/CLAUDE.md (or a project CLAUDE.md)."
echo
echo "  3) Make sure a Perplexity MCP server named 'perplexity-mcp' is configured."
echo "     See the README for the exact .mcp.json / 'claude mcp add' command."
echo
echo "Restart Claude Code (or /clear) so the hook is loaded."
