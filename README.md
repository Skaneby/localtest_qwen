# AI Agent – projektmall (Claude Code, Antigravity & Gemini CLI)

Denna mall ger varje nytt projekt samma arbetsflöde, verifieringskrav och designregler —
oavsett om du jobbar med **Claude Code** (lokalt eller på webben), **Google Antigravity**
(App, CLI, IDE) eller **Gemini CLI**.

## Struktur

```
CLAUDE.md                 Index för Claude Code — importerar .claude/rules/* med @-syntax
GEMINI.md                 Index för Gemini CLI & Antigravity — bryggar @./.agents/rules/* utan dubbelinläsning
AGENTS.md                 Kort pekare för AI-verktyg som följer AGENTS.md-standarden (Codex, Cursor m.fl.)

.agents/                  Huvudträd för Google Antigravity (och delade Agent Skills för Gemini CLI)
  hooks.json              SessionStart (init-tasks) + PreToolUse (security-guard)
  hooks/
    init-tasks.sh         Delat script som skapar tasks/ automatiskt (stödjer Antigravity & Gemini CLI)
    security-guard.py     Skyddshook som blockerar hårdkodade hemligheter och destruktiva kommandon
  rules/                  Modulära regler med YAML frontmatter + smarta triggers
    effort-levels.md      [always_on]      Effort-nivå (standard/high/xhigh) efter komplexitet
    workflow.md           [always_on]      Plan-first, extended thinking, orchestrators (/swarm, /boost, /teamwork)
    verification.md       [always_on]      Checklista innan en uppgift får markeras klar
    principles.md         [always_on]      Kärnprinciper (simplicity, no laziness, minimal impact) + task management
    security.md           [always_on]      Säkerhetsbaslinje (inga hemligheter, validering, injektion, least privilege)
    firebase-hosting.md   [model_decision] Laddas bara i Firebase-projekt (on-demand site provisioning)
    apple-hig.md          [model_decision] Laddas bara vid UI-/designuppgifter (Apple HIG)
  skills/                 Öppen Agent Skills-standard (läses av både Antigravity och Gemini CLI)
    ultraplan/SKILL.md    Djupplanering (xhigh effort, minst 3 alternativ + trade-offs)
    ultracode/SKILL.md    Implementering med full verifieringschecklista + code-reviewer
    plan/SKILL.md         Standardplanering till tasks/todo.md
    implement/SKILL.md    Genomför godkänd plan i tasks/todo.md steg för steg
    review/SKILL.md       Granska diff/ändring mot verifieringschecklistan
    security-audit/SKILL.md Djup säkerhetsgranskning (hemligheter, OWASP, auth, beroenden)
  agents/
    code-reviewer.md      Skrivskyddad subagent för Antigravity (view_file, grep_search, find_by_name, list_dir)

.gemini/                  Kompletterande träd för Gemini CLI
  settings.json           SessionStart (init-tasks) + BeforeTool (security-guard)
  commands/               Riktiga TOML slash-kommandon för Gemini CLI
    ultraplan.toml        /ultraplan
    ultracode.toml        /ultracode
    plan.toml             /plan
    implement.toml        /implement
    review.toml           /review
    security-audit.toml   /security-audit
  agents/
    code-reviewer.md      Skrivskyddad subagent för Gemini CLI (read_file, grep_search, glob, list_directory)

.claude/                  Parallellt träd för Claude Code (oförändrat)
  settings.json           SessionStart-hook: skapar tasks/ automatiskt om den saknas
  rules/
    effort-levels.md      Vilken effort-nivå (standard/high/xhigh) för olika uppgifter
    workflow.md           Plan-first, extended thinking, subagents, self-improvement loop
    verification.md       Checklista innan en uppgift får markeras klar
    principles.md         Kärnprinciper (simplicity, no laziness, minimal impact) + task management
    firebase-hosting.md   Firebase Hosting on-demand site provisioning (från 15 okt 2026)
    apple-hig.md          Apple HIG designregler för UI och visuellt material
  commands/
    ultraplan.md          Riktigt slash-command: /ultraplan (xhigh effort, flera lösningar)
    ultracode.md          Riktigt slash-command: /ultracode (high effort, verifieringschecklista)
    plan.md               Riktigt slash-command: /plan
    implement.md          Riktigt slash-command: /implement
    review.md             Riktigt slash-command: /review
  agents/
    code-reviewer.md      Subagent: läsbehörighet, granskar mot verification.md-checklistan

tasks/                    Delad projektdata (committas till git)
  todo.md                 Aktiv plan för DETTA projekt — uppdateras löpande
  lessons.md              Regler som förhindrar upprepade misstag, fylls på efter korrigeringar
```

## Varför denna uppdelning?

- **Progressiv kontextladdning i `.agents/rules/`:** Till skillnad från `CLAUDE.md` (som alltid
  laddar alla 6 regelfiler) använder `.agents/rules/*.md` YAML-frontmatter med `trigger: always_on`
  för kärnregler och `trigger: model_decision` för domänregler (`firebase-hosting.md`, `apple-hig.md`).
  Det sparar kontextfönster i projekt som inte använder Firebase eller UI.
- **Smart brygga i `GEMINI.md` utan dubbelinläsning:** `@./.agents/rules/...` inlinas av
  Gemini CLI:s Memory Import Processor, medan Antigravity bara behandlar `@./path` som en lätt
  sökvägsreferens (eftersom Antigravity kräver `@[label](path)` för inlining). Antigravity laddar
  istället reglerna direkt från `.agents/rules/` med respektive `trigger`.
- **Delade Agent Skills (`.agents/skills/`):** Följer den öppna Agent Skills-standarden som
  hittas automatiskt av både Antigravity och Gemini CLI, kompletterat med `.gemini/commands/*.toml`
  för snabba `/`-kommandon i Gemini CLI.
- **Parallellt `.claude/`-träd:** `.claude/` och `CLAUDE.md` hålls intakta och fristående så
  Claude Code (lokalt och på webben) fungerar exakt som tidigare.
- **`tasks/`** är data, unik per projekt — delas mellan alla agenter och committas till git så
  teamet (och alla AI-verktyg) ser samma plan och samma lärdomar.

## Hur du använder mallen

### Per projekt (GitHub-template)
1. På GitHub: klicka **"Use this template"** på detta repo för att skapa ett nytt,
   färdigfyllt repo.
2. Lokalt: `tasks/` skapas automatiskt vid sessionsstart av hooken i `.claude/settings.json`
   (Claude Code), `.agents/hooks.json` (Antigravity) eller `.gemini/settings.json` (Gemini CLI).
3. Uppdatera reglerna i både `.agents/rules/*.md` och `.claude/rules/*.md` här i mallen när du
   vill ändra standardbeteendet för *framtida* projekt.

### Globalt på din dator (Antigravity App/CLI/IDE, VS Code & Gemini CLI)
För att få samma regler, skills, `code-reviewer`-agent och säkerhetshooks i **alla** dina
projekt (även utan `.agents/` i repot):

```bash
git clone https://github.com/Skaneby/claude-project-template.git
cd claude-project-template
bash scripts/install-global.sh --dry-run   # förhandsgranska först
bash scripts/install-global.sh             # installera globalt
```

Scriptet installerar och slår ihop (med automatisk `.bak`-backup av befintliga JSON/`GEMINI.md`):
- **Antigravity App, Antigravity CLI, Antigravity IDE & Antigravity i VS Code:** `~/.gemini/config/` (`rules/`, `skills/`, `agents/`, `hooks/`, `hooks.json`)
- **Gemini CLI:** `~/.gemini/` (`GEMINI.md`, `commands/*.toml`, `agents/`, `settings.json`)
- **VS Code inbyggda Chat / Copilot** *(om VS Code är installerat)*: `Code/User/prompts/template-*.instructions.md`
