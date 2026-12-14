#!/bin/bash
# Links your Amp personal skills (amp clone user-skills) into ~/.agents/skills
# and ~/.claude/skills, and keeps the checkout current with a background git pull.
# Safe to re-run. Existing skill folders are moved to a timestamped backup, never deleted.
set -euo pipefail

SKILLS_DIR="${SKILLS_DIR:-$HOME/.user-skills}"
PULL_MINUTES="${PULL_MINUTES:-30}"
LINKS=("$HOME/.agents/skills" "$HOME/.claude/skills")
STAMP="$(date +%Y%m%d-%H%M%S)"
LABEL="user-skills-pull"

command -v git >/dev/null || { echo "❌ git not found"; exit 1; }

# 1. Clone (or update) the personal skills repository
if [ -d "$SKILLS_DIR/.git" ]; then
  echo "Updating $SKILLS_DIR..."
  git -C "$SKILLS_DIR" pull --ff-only --quiet
else
  command -v amp >/dev/null || { echo "❌ amp CLI not found. Install it from https://ampcode.com and sign in first."; exit 1; }
  echo "Cloning personal skills into $SKILLS_DIR..."
  if ! amp clone user-skills "$SKILLS_DIR"; then
    echo "❌ Clone failed. If your personal skills repository doesn't exist yet, import or create a skill first (see README)."
    exit 1
  fi
fi
echo "✓ Personal skills at $SKILLS_DIR"

# 2. Point ~/.agents/skills and ~/.claude/skills at the checkout, backing up what's there
for link in "${LINKS[@]}"; do
  mkdir -p "$(dirname "$link")"
  if [ -L "$link" ] && [ "$(readlink "$link")" = "$SKILLS_DIR" ]; then
    echo "✓ $link already linked"
    continue
  fi
  if [ -e "$link" ] || [ -L "$link" ]; then
    backup="$link.backup-$STAMP"
    mv "$link" "$backup"
    echo "→ Moved existing $link to $backup"
    # Warn about skills in the backup that the personal repo doesn't have
    missing=()
    while IFS= read -r skill_md; do
      name="$(basename "$(dirname "$skill_md")")"
      [ -f "$SKILLS_DIR/$name/SKILL.md" ] || missing+=("$name")
    done < <(find -L "$backup" -maxdepth 5 -name SKILL.md 2>/dev/null)
    if [ ${#missing[@]} -gt 0 ]; then
      echo "⚠️  Not in your personal skills yet: ${missing[*]}"
      echo "   Import them from $backup with Amp before deleting the backup."
    fi
  fi
  ln -s "$SKILLS_DIR" "$link"
  echo "✓ Linked $link -> $SKILLS_DIR"
done

# 3. Pull automatically every $PULL_MINUTES minutes
GIT_BIN="$(command -v git)"
# The pull authenticates through `amp git-credential-helper`, so the job needs amp on its PATH;
# launchd and systemd start jobs with a minimal PATH that lacks ~/.local/bin.
JOB_PATH="/usr/local/bin:/usr/bin:/bin:/usr/sbin:/sbin"
command -v amp >/dev/null && JOB_PATH="$(dirname "$(command -v amp)"):$JOB_PATH"
PULL_CMD="/usr/bin/env PATH=$JOB_PATH $GIT_BIN -C $SKILLS_DIR pull --ff-only --quiet"

if [[ "$(uname -s)" == "Darwin" ]]; then
  plist="$HOME/Library/LaunchAgents/$LABEL.plist"
  mkdir -p "$(dirname "$plist")" "$HOME/Library/Logs"
  cat > "$plist" <<EOF
<?xml version="1.0" encoding="UTF-8"?>
<!DOCTYPE plist PUBLIC "-//Apple//DTD PLIST 1.0//EN" "http://www.apple.com/DTDs/PropertyList-1.0.dtd">
<plist version="1.0">
<dict>
  <key>Label</key><string>$LABEL</string>
  <key>ProgramArguments</key>
  <array><string>/bin/sh</string><string>-c</string><string>$PULL_CMD</string></array>
  <key>StartInterval</key><integer>$((PULL_MINUTES * 60))</integer>
  <key>RunAtLoad</key><true/>
  <key>StandardErrorPath</key><string>$HOME/Library/Logs/$LABEL.log</string>
</dict>
</plist>
EOF
  launchctl bootout "gui/$(id -u)/$LABEL" 2>/dev/null || true
  launchctl bootstrap "gui/$(id -u)" "$plist"
  echo "✓ launchd agent $LABEL pulls every $PULL_MINUTES min (log: ~/Library/Logs/$LABEL.log)"
else
  unit_dir="$HOME/.config/systemd/user"
  mkdir -p "$unit_dir"
  cat > "$unit_dir/$LABEL.service" <<EOF
[Unit]
Description=Pull Amp personal skills
Wants=network-online.target
After=network-online.target

[Service]
Type=oneshot
ExecStart=$PULL_CMD
EOF
  cat > "$unit_dir/$LABEL.timer" <<EOF
[Unit]
Description=Pull Amp personal skills every $PULL_MINUTES minutes

[Timer]
OnBootSec=2min
OnUnitActiveSec=${PULL_MINUTES}min
Persistent=true

[Install]
WantedBy=timers.target
EOF
  systemctl --user daemon-reload
  systemctl --user enable --now "$LABEL.timer"
  echo "✓ systemd timer $LABEL pulls every $PULL_MINUTES min (log: journalctl --user -u $LABEL)"
fi

echo "✓ Skills setup done. Restart Claude Code, and run 'thread: reload configuration' in open Amp threads."
