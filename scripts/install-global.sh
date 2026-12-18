#!/usr/bin/env bash
# Installs this template's Gemini / Antigravity / VS Code rules, skills, subagents,
# and hooks into user-global configuration directories without overwriting custom settings.
#
# Targets:
#   1. Antigravity (App, CLI, IDE & VS Code extension): ~/.gemini/config/
#   2. Gemini CLI:                                      ~/.gemini/
#   3. VS Code built-in Chat / Copilot (if installed):  Code/User/prompts/
#
# Usage:
#   bash scripts/install-global.sh [--dry-run] [--home <path>] [--skip-vscode]

set -euo pipefail

DRY_RUN=0
SKIP_VSCODE=0
TARGET_HOME="$HOME"

while [ "$#" -gt 0 ]; do
  case "$1" in
    --dry-run)
      DRY_RUN=1
      shift
      ;;
    --skip-vscode)
      SKIP_VSCODE=1
      shift
      ;;
    --home)
      TARGET_HOME="${2:?Missing path after --home}"
      shift 2
      ;;
    -h|--help)
      sed -n '2,12p' "$0" | sed 's/^# \{0,1\}//'
      exit 0
      ;;
    *)
      echo "Unknown option: $1" >&2
      exit 1
      ;;
  esac
done

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
REPO_ROOT="$(cd "$SCRIPT_DIR/.." && pwd)"

AG_CONFIG="$TARGET_HOME/.gemini/config"
GEMINI_DIR="$TARGET_HOME/.gemini"

# Detect VS Code User directory (macOS or Linux)
VSCODE_USER_DIR=""
if [ "$SKIP_VSCODE" -eq 0 ]; then
  if [ -d "$TARGET_HOME/Library/Application Support/Code/User" ]; then
    VSCODE_USER_DIR="$TARGET_HOME/Library/Application Support/Code/User"
  elif [ -d "$TARGET_HOME/.config/Code/User" ]; then
    VSCODE_USER_DIR="$TARGET_HOME/.config/Code/User"
  fi
fi

log() {
  printf '%s\n' "$*"
}

run_or_echo() {
  if [ "$DRY_RUN" -eq 1 ]; then
    printf '[dry-run] %s\n' "$*"
  else
    "$@"
  fi
}

log "Installing global agent configuration from: $REPO_ROOT"
log "Target HOME: $TARGET_HOME"
[ "$DRY_RUN" -eq 1 ] && log "Mode: DRY RUN (no files will be modified)"

# ---------------------------------------------------------------------------
# 1. Antigravity global config (~/.gemini/config/)
#    Shared by Antigravity App, Antigravity CLI, Antigravity IDE & VS Code ext.
# ---------------------------------------------------------------------------
log ""
log "-> [1/3] Antigravity (App, CLI, IDE & VS Code extension): $AG_CONFIG"
run_or_echo mkdir -p "$AG_CONFIG/rules" "$AG_CONFIG/skills" "$AG_CONFIG/agents" "$AG_CONFIG/hooks"

for f in "$REPO_ROOT/.agents/rules/"*.md; do
  run_or_echo cp "$f" "$AG_CONFIG/rules/"
done

for d in "$REPO_ROOT/.agents/skills/"*/; do
  skill_name="$(basename "$d")"
  run_or_echo mkdir -p "$AG_CONFIG/skills/$skill_name"
  run_or_echo cp -R "$d." "$AG_CONFIG/skills/$skill_name/"
done

for f in "$REPO_ROOT/.agents/agents/"*.md; do
  run_or_echo cp "$f" "$AG_CONFIG/agents/"
done

run_or_echo cp "$REPO_ROOT/.agents/hooks/init-tasks.sh" "$AG_CONFIG/hooks/init-tasks.sh"
run_or_echo cp "$REPO_ROOT/.agents/hooks/security-guard.py" "$AG_CONFIG/hooks/security-guard.py"
run_or_echo chmod +x "$AG_CONFIG/hooks/init-tasks.sh" "$AG_CONFIG/hooks/security-guard.py"

# Safely merge global Antigravity hooks into ~/.gemini/config/hooks.json with absolute script paths
if [ "$DRY_RUN" -eq 1 ]; then
  log "[dry-run] Merge init-tasks & security-guard into $AG_CONFIG/hooks.json"
else
  python3 - "$AG_CONFIG/hooks.json" "$AG_CONFIG/hooks" <<'PY'
import json, pathlib, shutil, sys

hooks_file = pathlib.Path(sys.argv[1])
hooks_dir = sys.argv[2]

existing = {}
if hooks_file.exists():
    shutil.copy2(hooks_file, hooks_file.with_suffix(".json.bak"))
    try:
        loaded = json.loads(hooks_file.read_text(encoding="utf-8"))
        if isinstance(loaded, dict):
            existing = loaded
    except json.JSONDecodeError:
        pass

existing["init-tasks"] = {
    "SessionStart": [
        {
            "type": "command",
            "command": f'bash "{hooks_dir}/init-tasks.sh" --antigravity',
            "timeout": 10,
        }
    ]
}
existing["security-guard"] = {
    "PreToolUse": [
        {
            "matcher": "run_command|write_to_file|replace_file_content|multi_replace_file_content",
            "hooks": [
                {
                    "type": "command",
                    "command": f'python3 "{hooks_dir}/security-guard.py" --antigravity',
                    "timeout": 5,
                }
            ],
        }
    ]
}

hooks_file.write_text(json.dumps(existing, indent=2) + "\n", encoding="utf-8")
PY
fi

# ---------------------------------------------------------------------------
# 2. Gemini CLI global config (~/.gemini/)
# ---------------------------------------------------------------------------
log ""
log "-> [2/3] Gemini CLI global config: $GEMINI_DIR"
run_or_echo mkdir -p "$GEMINI_DIR/commands" "$GEMINI_DIR/agents"

for f in "$REPO_ROOT/.gemini/commands/"*.toml; do
  run_or_echo cp "$f" "$GEMINI_DIR/commands/"
done

for f in "$REPO_ROOT/.gemini/agents/"*.md; do
  run_or_echo cp "$f" "$GEMINI_DIR/agents/"
done

# Write ~/.gemini/GEMINI.md bridging to ~/.gemini/config/rules/*.md via absolute @/path imports.
# Gemini CLI inlines @/path; Antigravity treats plain @/path as a lightweight reference (no duplication).
if [ "$DRY_RUN" -eq 1 ]; then
  log "[dry-run] Write $GEMINI_DIR/GEMINI.md (backing up existing file if present)"
  log "[dry-run] Merge SessionStart & BeforeTool hooks into $GEMINI_DIR/settings.json"
else
  if [ -f "$GEMINI_DIR/GEMINI.md" ]; then
    cp "$GEMINI_DIR/GEMINI.md" "$GEMINI_DIR/GEMINI.md.bak"
  fi
  cat > "$GEMINI_DIR/GEMINI.md" <<EOF
# Global Gemini & Antigravity Instructions

@$AG_CONFIG/rules/effort-levels.md
@$AG_CONFIG/rules/workflow.md
@$AG_CONFIG/rules/verification.md
@$AG_CONFIG/rules/principles.md
@$AG_CONFIG/rules/security.md
@$AG_CONFIG/rules/firebase-hosting.md
@$AG_CONFIG/rules/apple-hig.md

Projektspecifikt: se \`tasks/todo.md\` för aktiv plan och \`tasks/lessons.md\` för tidigare korrigeringar.
Återanvändbara arbetsflöden (Skills): se \`$AG_CONFIG/skills/\`.
EOF

  python3 - "$GEMINI_DIR/settings.json" "$AG_CONFIG/hooks" <<'PY'
import json, pathlib, shutil, sys

settings_file = pathlib.Path(sys.argv[1])
hooks_dir = sys.argv[2]

data = {}
if settings_file.exists():
    shutil.copy2(settings_file, settings_file.with_suffix(".json.bak"))
    try:
        loaded = json.loads(settings_file.read_text(encoding="utf-8"))
        if isinstance(loaded, dict):
            data = loaded
    except json.JSONDecodeError:
        pass

hooks = data.setdefault("hooks", {})

def upsert_hook(event: str, matcher: str, entry: dict) -> None:
    groups = hooks.setdefault(event, [])
    for group in groups:
        if group.get("matcher") == matcher:
            group_hooks = group.setdefault("hooks", [])
            for idx, h in enumerate(group_hooks):
                if h.get("name") == entry["name"]:
                    group_hooks[idx] = entry
                    return
            group_hooks.append(entry)
            return
    groups.append({"matcher": matcher, "hooks": [entry]})

upsert_hook(
    "SessionStart",
    "startup",
    {
        "name": "init-tasks",
        "type": "command",
        "command": f'bash "{hooks_dir}/init-tasks.sh" --gemini-cli',
        "timeout": 10000,
        "description": "Skapar tasks/todo.md och tasks/lessons.md automatiskt om tasks/ saknas",
    },
)
upsert_hook(
    "BeforeTool",
    "run_shell_command|write_file|replace",
    {
        "name": "security-guard",
        "type": "command",
        "command": f'python3 "{hooks_dir}/security-guard.py" --gemini-cli',
        "timeout": 5000,
        "description": "Blockerar hårdkodade hemligheter vid filskrivning och destruktiva shell-kommandon",
    },
)

settings_file.write_text(json.dumps(data, indent=2) + "\n", encoding="utf-8")
PY
fi

# ---------------------------------------------------------------------------
# 3. VS Code built-in Chat / Copilot global instructions (optional / auto-detected)
# ---------------------------------------------------------------------------
log ""
if [ -n "$VSCODE_USER_DIR" ]; then
  VSCODE_PROMPTS="$VSCODE_USER_DIR/prompts"
  log "-> [3/3] VS Code built-in Chat / Copilot global instructions: $VSCODE_PROMPTS"
  run_or_echo mkdir -p "$VSCODE_PROMPTS"

  if [ "$DRY_RUN" -eq 1 ]; then
    log "[dry-run] Generate template-*.instructions.md files in $VSCODE_PROMPTS from .agents/rules/"
  else
    python3 - "$REPO_ROOT/.agents/rules" "$VSCODE_PROMPTS" <<'PY'
import pathlib, re, sys

rules_dir = pathlib.Path(sys.argv[1])
prompts_dir = pathlib.Path(sys.argv[2])

def strip_frontmatter(text: str) -> tuple[dict[str, str], str]:
    meta: dict[str, str] = {}
    if text.startswith("---\n"):
        end = text.find("\n---\n", 4)
        if end != -1:
            for line in text[4:end].splitlines():
                if ":" in line:
                    k, v = line.split(":", 1)
                    meta[k.strip()] = v.strip().strip('"')
            return meta, text[end + 5:].lstrip("\n")
    return meta, text

for rule_file in sorted(rules_dir.glob("*.md")):
    meta, body = strip_frontmatter(rule_file.read_text(encoding="utf-8"))
    trigger = meta.get("trigger", "always_on")
    desc = meta.get("description", rule_file.stem)
    out_path = prompts_dir / f"template-{rule_file.stem}.instructions.md"
    if trigger == "always_on":
        fm = f'---\napplyTo: "**"\ndescription: "{desc}"\n---\n'
    else:
        # Description-driven progressive loading in VS Code Chat
        fm = f'---\ndescription: "{desc}"\n---\n'
    out_path.write_text(fm + body, encoding="utf-8")
PY
  fi
else
  log "-> [3/3] VS Code User directory not detected (skipped; Antigravity VS Code extension still uses $AG_CONFIG)."
fi

log ""
log "Done! Global configuration installed."
log "Note: Restart Antigravity / VS Code (or run /hooks & /agents reload in CLI) to pick up changes."
