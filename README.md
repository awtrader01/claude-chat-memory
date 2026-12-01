<div align="center">

# claude-chat-memory

**Carry the thread across `/clear` in Claude Code: one short file, two words to save, zero words to restore.**

![Claude Code](https://img.shields.io/badge/Claude%20Code-ready-D97757)
![Gemini](https://img.shields.io/badge/Gemini%20%2F%20Antigravity-GEMINI.md-4285F4)
![No code](https://img.shields.io/badge/runtime-none%2C%20just%20rules-lightgrey)
![License](https://img.shields.io/badge/license-MIT-green)

[Русская версия](README.ru.md)

</div>

---

Long sessions get expensive: every tool call re-reads the whole conversation. The cheap fix is to
`/clear` often, but then the model forgets where you were. This repo is the workflow I use every day
to keep both: a tiny "where we stopped" note that the model writes on request and reads by itself
in the next chat.

```text
you:     fix the retry logic in the alert bot +m
claude:  ...does the task...
         Remembered

/clear

you:     now add the /help command
claude:  We stopped at the alert bot: retry logic fixed and deployed, /help is next. Doing it now…
```

## How it works

```
   chat 1                            .claude/chat-memory.md                    chat 2 (after /clear)
 ┌──────────┐   message ends   ┌──────────────────────────────┐  first message  ┌──────────┐
 │  task…   │ ───── +m ──────▶ │ goal · done · state ·        │ ──── read ─────▶ │ "We      │
 │          │   (overwrite)    │ decisions · files · next     │   (automatic)   │ stopped  │
 └──────────┘                  │ ≤ 30 lines, no history       │                 │ at…"     │
                               └──────────────────────────────┘                 └──────────┘
```

- **Save:** end a message with `+m` (or write "remember chat"). The model does the task first, then
  **overwrites** `.claude/chat-memory.md` in the project folder (or `~/.claude/chat-memory.md` when
  there is no project): goal, what is done, current state, decisions and why, key files, open
  questions, next step. Up to ~30 lines, stale lines deleted, no history log.
- **Restore:** in the first message of a new chat the model reads the file on its own, says in one
  sentence where you stopped and carries on. If the new task is unrelated, the note just stays in
  the background.

There is no code to run: the behaviour is a block of rules in your global `CLAUDE.md`, which Claude
Code loads into every session.

### Why not just Claude Code's built-in memory?

They solve different problems and work well together:

| | Built-in auto memory (`MEMORY.md`) | chat-memory.md |
|---|---|---|
| Holds | durable facts: who you are, conventions, references | the current thread: what we are doing right now |
| Lifetime | months | until the next `+m` overwrites it |
| Size | grows, one line per fact | ~30 lines, always rewritten |
| Written | when the model decides | when you say `+m` |

## Install

**Windows (PowerShell):**

```powershell
git clone https://github.com/awtrader01/claude-chat-memory.git
cd claude-chat-memory
.\install.ps1            # English rules, trigger +m
.\install.ps1 -Lang ru   # Russian rules, trigger +з / «запомни чат»
```

**macOS / Linux:**

```bash
git clone https://github.com/awtrader01/claude-chat-memory.git
cd claude-chat-memory
./install.sh             # or: ./install.sh ru
```

The installer appends the rules to `~/.claude/CLAUDE.md` (or `$CLAUDE_CONFIG_DIR/CLAUDE.md`) between
two marker comments and keeps a `.bak` copy. Running it again replaces the block instead of adding a
second one; `-Uninstall` / `--uninstall` removes it and leaves the rest of your file as it was.

Prefer to do it by hand? Copy [`claude/memory-rules.en.md`](claude/memory-rules.en.md) into your
`CLAUDE.md`. Change `+m` to any trigger you like.

Tip: add `.claude/chat-memory.md` to your project's `.gitignore` if you do not want the note in
commits.

An example of a good note: [`templates/chat-memory.example.md`](templates/chat-memory.example.md).

## The Gemini side

If you also hand work to Gemini (Antigravity CLI / Gemini CLI), the same idea applies, with files
the CLI loads by itself instead of a long conversation:

| File | Role |
|---|---|
| [`gemini/GEMINI.md`](gemini/GEMINI.md) | Rules for every job, put it in the root of Gemini's work folder: stay in the task folder, no exploring, work in stages, short replies |
| [`gemini/project-GEMINI.example.md`](gemini/project-GEMINI.example.md) | Short project context (≤40 lines), one per project subfolder |
| [`gemini/STATUS.example.md`](gemini/STATUS.example.md) | Written by Gemini after every stage: a stopped job can be resumed by a **fresh** conversation that reads it |

Why fresh conversations: every message in an agy / Gemini CLI conversation re-sends its whole
history, so a conversation that once looked at a video or big files gets very expensive. A new
conversation plus `STATUS.md` (or a `NOTES.md` memo of up to ~30 lines) costs a few hundred tokens.

Note: Gemini CLI and Antigravity look for `GEMINI.md` from the current folder up to the git root, so
make the work folder a git repository (`git init`) or the root file will not load.

The full Claude ↔ Gemini setup (MCP server, delegation rules, on/off switch) lives in
[claude-gemini-helper](https://github.com/awtrader01/claude-gemini-helper).

## License

[MIT](LICENSE)
