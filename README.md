# llm-policies

Tells AI coding tools what lab data they may not use. The policy is in [policy.md](policy.md), and
the installer adds it to what each tool reads at the start of every session.

## Install

Run this on each computer with access to the lab NAS, and again whenever the policy changes.

**Linux or Mac:** paste into a terminal. Installs for everyone who uses the computer.

```
curl -fsSL https://raw.githubusercontent.com/ejhonglab/llm-policies/main/install.sh | sudo sh
```

**Windows:** paste into PowerShell. Installs only for you.

```
irm https://raw.githubusercontent.com/ejhonglab/llm-policies/main/install.ps1 | iex
```

Then restart any AI tools that are open.

## Details

| Company | Tools | File (in each home folder) |
|---|---|---|
| Anthropic | Claude Code | `.claude/rules/llm-policies.md` |
| OpenAI | Codex | `.codex/AGENTS.md` |
| Google | Gemini CLI, Antigravity | `.gemini/GEMINI.md` |
| Microsoft / GitHub | Copilot (CLI, VS Code) | `.copilot/instructions/llm-policies.instructions.md` |
| xAI | Grok Build | `.grok/rules/llm-policies.md` |

- Your own instructions in `AGENTS.md` and `GEMINI.md` are kept. The policy goes between two
  `llm-policies` comments, which you can delete to uninstall. Delete the other files whole.
- To install only for yourself on Linux or a Mac, leave out `sudo`.
- These are instructions, not a lock: tools should follow them, but nothing blocks access.
- Chat websites and apps don't read these files. Don't upload the data there.
- WSL counts as a separate Linux computer.
