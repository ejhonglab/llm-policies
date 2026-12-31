# llm-policies

Tells AI coding tools what lab data they may not use. The policy is in [policy.md](policy.md), and
the installer adds it to what each tool reads at the start of every session.

## Install

Run this once on each computer with access to the lab NAS. It then checks for a new policy every day.

**Linux or Mac:** paste into a terminal. Installs for everyone who uses the computer.

```
curl -fsSL https://raw.githubusercontent.com/ejhonglab/llm-policies/main/install.sh | sudo sh
```

**Windows:** paste into PowerShell. Installs only for you.

```
irm https://raw.githubusercontent.com/ejhonglab/llm-policies/main/install.ps1 | iex
```

It lists the files it installs. AI tools that are already open may need to be restarted for it to take
effect, or [told to reload](#sessions-that-are-already-open).

## Details

| Company | Tools | File (in each home folder) |
|---|---|---|
| Anthropic | Claude Code | `.claude/rules/llm-policies.md` |
| OpenAI | Codex | `.codex/AGENTS.md` |
| Google | Gemini CLI, Antigravity | `.gemini/GEMINI.md` |
| Microsoft / GitHub | Copilot (CLI, VS Code) | `.copilot/instructions/llm-policies.instructions.md` |
| xAI | Grok Build | `.grok/rules/llm-policies.md` |

- Your own instructions in `AGENTS.md` and `GEMINI.md` are kept. The policy goes between two
  `llm-policies` comments.
- To uninstall, first stop the daily update, then delete what is between those comments, and the
  other files whole.
  - Linux: `sudo rm /etc/cron.daily/llm-policies`
  - Mac: `sudo launchctl bootout system/org.ejhonglab.llm-policies` and
    `sudo rm /Library/LaunchDaemons/org.ejhonglab.llm-policies.plist`
  - Windows: `Unregister-ScheduledTask llm-policies`
- To install only for yourself on Linux or a Mac, leave out `sudo`. This doesn't update daily.
- The daily update only downloads `policy.md`. After a change to the installer, run it again.
- These are instructions, not a lock: tools should follow them, but nothing blocks access.
- Chat websites and apps don't read these files. Don't upload the data there.
- WSL counts as a separate Linux computer.

### Sessions that are already open

They may not have the latest policy until you do one of these (from each tool's documentation):

| Tool | To reload |
|---|---|
| Claude Code | `/compact` (this also summarizes the conversation so far) |
| Gemini CLI | `/memory refresh` |
| Copilot CLI | `/restart` (this restores open sessions) |
| Others | Restart the tool |

Or, in any tool, say: "Read `~/.claude/rules/llm-policies.md` and follow it."
