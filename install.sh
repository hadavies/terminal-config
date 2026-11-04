#!/bin/bash
set -e

echo "Installing terminal config..."

# Get the absolute path to the repo
REPO_PATH="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
DIR_NAME="$(basename "$REPO_PATH")"
DIR_PARENT="$(dirname "$REPO_PATH")"

OS="$(uname -s)"

# Install dependencies first (before moving anything around)
if [[ "$OS" == "Darwin" ]]; then
  if ! command -v brew &> /dev/null; then
    echo "❌ Homebrew not found. Install from https://brew.sh"
    exit 1
  fi
  echo "Installing dependencies (Homebrew)..."
  brew install starship fzf zsh-syntax-highlighting zsh-autosuggestions bat fd
elif command -v dnf &> /dev/null; then
  echo "Installing dependencies (dnf, may prompt for sudo password)..."
  sudo dnf install -y zsh fzf fd-find bat zsh-syntax-highlighting zsh-autosuggestions \
    jetbrains-mono-fonts-all util-linux-user curl
else
  echo "❌ Unsupported system: need Homebrew (macOS) or dnf (Fedora)"
  exit 1
fi

mkdir -p "$HOME/.local/bin"

# Starship isn't in the Fedora repos, so use the official installer into ~/.local/bin
if ! command -v starship &> /dev/null && [ ! -x "$HOME/.local/bin/starship" ]; then
  echo "Installing starship..."
  curl -sS https://starship.rs/install.sh | sh -s -- -y -b "$HOME/.local/bin"
  echo "✓ starship installed"
else
  echo "✓ starship already installed"
fi

# Check for mise
if ! command -v mise &> /dev/null && [ ! -f "$HOME/.local/bin/mise" ]; then
  echo "Installing mise..."
  curl https://mise.run | sh
  echo "✓ mise installed"
else
  echo "✓ mise already installed"
fi

# If the directory doesn't start with a dot, rename it
if [[ "$DIR_NAME" != .* ]]; then
  echo "Renaming $DIR_NAME to .$DIR_NAME..."
  NEW_REPO_PATH="$DIR_PARENT/.$DIR_NAME"
  mv "$REPO_PATH" "$NEW_REPO_PATH"
  REPO_PATH="$NEW_REPO_PATH"
  DIR_NAME=".$DIR_NAME"
  echo "✓ Renamed to hidden directory"
fi

# Create necessary directories
mkdir -p ~/.config/ghostty

# Newer Ghostty creates an empty config.ghostty template, which is loaded after
# `config` and would shadow it if ever edited. Remove it if it's only comments.
GHOSTTY_TEMPLATE="$HOME/.config/ghostty/config.ghostty"
if [ -f "$GHOSTTY_TEMPLATE" ] && [ ! -L "$GHOSTTY_TEMPLATE" ] && ! grep -qvE '^\s*(#|$)' "$GHOSTTY_TEMPLATE"; then
  rm "$GHOSTTY_TEMPLATE"
  echo "✓ Removed empty Ghostty config.ghostty template"
fi

# Create symlinks
echo "Setting up symlinks..."
ln -sf "$REPO_PATH/zsh/.zshrc" ~/.zshrc
ln -sf "$REPO_PATH/config/ghostty/config" ~/.config/ghostty/config
ln -sf "$REPO_PATH/config/starship.toml" ~/.config/starship.toml

# Make zsh the login shell
ZSH_PATH="$(command -v zsh)"
if [[ "$(basename "${SHELL:-}")" != "zsh" ]]; then
  echo "Changing login shell to $ZSH_PATH (may prompt for password)..."
  chsh -s "$ZSH_PATH" || echo "⚠️  Couldn't change shell; run: chsh -s $ZSH_PATH"
fi

echo "✓ Terminal config installed!"
echo "→ Log out and back in (for the shell change) or run: exec zsh"
