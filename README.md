# Terminal Config

Fast, modern terminal setup with Ghostty, Starship, and optimized zsh.

## Quick Setup

```bash
git clone https://github.com/hadavies/terminal-config.git
cd terminal-config
chmod +x install.sh
./install.sh
exec zsh
```

## What's Included

- **Ghostty** — Modern GPU-accelerated terminal emulator
- **Starship** — Git-aware prompt with real-time status
- **zsh** — Enhanced shell with:
  - Syntax highlighting
  - Auto-suggestions
  - FZF integration for history & file search
  - Git aliases & functions
- **Dependencies** — fzf, fd, bat for better CLI

## Features

### Git Integration
- Real-time branch and status display in prompt
- Quick aliases: `g` (git), `ga` (add), `gp` (push), etc.
- Fuzzy branch checkout: `gco-fzf`
- Fuzzy log search: `glf`

### Shell Keybindings
- `Ctrl+R` — Fuzzy search command history
- `Ctrl+T` — Fuzzy find files
- `Ctrl+L` — Accept auto-suggestion
- `↑/↓` — Search history backwards/forwards
- `Ctrl+W` — Delete word backwards
- `Ctrl+U` — Delete line backwards

### Better Tools
- `cat` → `bat` (syntax highlighting)
- `find` → `fd` (faster, friendlier)
- `ls` → `ls -lh` (always human-readable)

## Notes

- Auth tokens and session data stay local (not synced)
- Uses Homebrew on macOS, dnf on Fedora (starship via its official installer)
- Tested on macOS and Fedora with zsh

## Agent Skills

General skills live in one place: your Amp personal skills repository (`amp clone user-skills`). `skills/setup.sh` clones it to `~/.user-skills`, symlinks `~/.agents/skills` and `~/.claude/skills` to it so Amp, Claude Code and other local agents read the same copy, and pulls it every 30 minutes (systemd user timer on Fedora, launchd agent on macOS). Project-specific skills stay in each repo under `.agents/skills/`.

On each machine, once:

1. **Import local-only skills first.** The setup replaces `~/.agents/skills` and `~/.claude/skills` with symlinks, and Amp in an orb can't read your local files. In an Amp CLI thread on the machine, run:

   ```
   Import all my skills from ~/.agents/skills and ~/.claude/skills into my personal skills
   ```

   Review the change and let Amp push it.
2. Run the setup:

   ```bash
   git -C ~/.terminal-config pull
   ~/.terminal-config/skills/setup.sh
   ```

   Existing skill folders move to `~/.agents/skills.backup-<timestamp>` and `~/.claude/skills.backup-<timestamp>`. The script lists any backed-up skill your personal repo lacks. Delete the backups once nothing is missing.
3. Restart Claude Code. In open Amp threads, run `thread: reload configuration`.

To change a skill, edit it in `~/.user-skills`, then commit and push, or ask Amp to change your personal skill. Other machines pick it up on the next pull. Set `SKILLS_DIR` or `PULL_MINUTES` before running the setup to change the location or interval.

## Customize

Edit individual files in the `config/` and `zsh/` directories to suit your preferences.
