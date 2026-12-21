@AGENTS.md

## Claude Code only

- Before opening a PR, run the `gdscript-reviewer` subagent on your diff and fix what it finds.
- Use `/compact` when a session gets long; start a new session for each new task.
- MCP servers in this repo: `godot-ai` (live Godot editor), `sculta` (hard-surface models),
  `blender` (Blender), `context7` (up-to-date docs). Check them with `/mcp`.
- When you need Godot API details, ask Context7 for Godot 4.7 docs before writing code.
