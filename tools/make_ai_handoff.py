"""Builds CLAUDE.md and GEMINI.md from .kiro/steering/handoff.md and art-style.md,
so the project can move to Claude Code or Gemini CLI. Run: python tools/make_ai_handoff.py"""
import pathlib
root = pathlib.Path(__file__).resolve().parent.parent
handoff = (root / ".kiro/steering/handoff.md").read_text(encoding="utf-8")
art = (root / ".kiro/steering/art-style.md").read_text(encoding="utf-8")
body = handoff.split("\n", 1)[1]
TOOLS = {
    "CLAUDE.md": ("Claude (Claude Code, claude.ai Projects)",
        "- Claude Code reads this file automatically from the repo root. In claude.ai, upload it to the Project's knowledge.\n"
        "- Use the terminal tools to run Godot headless (see Testing and Sandbox notes). Use `gh` for pull requests.\n"
        "- Keep answers short: the owner has a limited budget."),
    "GEMINI.md": ("Gemini (Gemini CLI, Gemini Code Assist)",
        "- Gemini CLI reads this file automatically from the repo root (it is its context file).\n"
        "- Use the shell tool to run Godot headless (see Testing and Sandbox notes). Use `gh` for pull requests.\n"
        "- Keep answers short: the owner has a limited budget."),
}
for name, (who, notes) in TOOLS.items():
    text = f"""# Karosa: project guide for {who}

This file is generated from `.kiro/steering/handoff.md` (the Kiro handoff) by `tools/make_ai_handoff.py`.
Edit the handoff, then rerun the script, so CLAUDE.md, GEMINI.md and the Kiro steering stay the same.

## Notes for this assistant
{notes}
- The game: Godot 4.8 stable, GDScript only, art and sound made in code. Repo `Patrickuunn/Karosa`, branch from `main`, open PRs into `main`; the owner merges.
- Anything below that talks about Kiro (steering files, Kiro accounts) applies to you too: treat "the assistant" as you.

## Art style (owner-approved, keep it)
{art.split(chr(10), 1)[1]}
{body}"""
    (root / name).write_text(text, encoding="utf-8")
    print("wrote", name, len(text.splitlines()), "lines")
