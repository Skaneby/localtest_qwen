# Agent Instructions

This template maintains parallel instruction trees with the same engineering standards:

- **Gemini / Antigravity & open-standard tools (Codex, Cursor, etc.):**
  see `GEMINI.md`, `.agents/rules/` (with `always_on` and `model_decision` triggers), `.agents/skills/` (reusable workflows), and `.agents/agents/`.
- **Gemini CLI:** reads `GEMINI.md`, `.agents/skills/`, and `.gemini/` (`commands/*.toml`, `agents/`, `settings.json`).
- **Claude Code:** reads `CLAUDE.md` and `.claude/` (`rules/`, `commands/`, `agents/`, `settings.json`).
- **Project state (shared):** see `tasks/todo.md` for the active plan and `tasks/lessons.md` for lessons learned.
