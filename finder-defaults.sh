#!/usr/bin/env bash
# Finder and screenshot settings. Not run by install.sh, since these are
# preferences: run it yourself if you want them.
set -euo pipefail

defaults write com.apple.finder ShowPathbar -bool true
defaults write com.apple.finder ShowStatusBar -bool true
defaults write NSGlobalDomain AppleShowAllExtensions -bool true
defaults write com.apple.finder FXDefaultSearchScope -string SCcf # search the current folder

mkdir -p "$HOME/Screenshots"
defaults write com.apple.screencapture location -string "$HOME/Screenshots"
defaults write com.apple.screencapture type -string png

# Restart them so the settings apply now; one may not be running
killall Finder SystemUIServer 2>/dev/null || true
echo "Finder and screenshot settings applied"
