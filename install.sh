#!/usr/bin/env bash
set -euo pipefail
ROOT="$(cd "$(dirname "$0")" && pwd)"
command -v jq >/dev/null || { echo 'Install jq first: brew install jq' >&2; exit 1; }
command -v curl >/dev/null || { echo 'curl is required' >&2; exit 1; }
mkdir -p "$HOME/scripts" "$HOME/.hammerspoon" "$HOME/.config/fix-grammar"
if [[ -f "$HOME/scripts/fix-grammar.sh" ]]; then cp "$HOME/scripts/fix-grammar.sh" "$HOME/scripts/fix-grammar.sh.backup.$(date +%Y%m%d%H%M%S)"; fi
if [[ -f "$HOME/.hammerspoon/init.lua" ]]; then cp "$HOME/.hammerspoon/init.lua" "$HOME/.hammerspoon/init.lua.backup.$(date +%Y%m%d%H%M%S)"; fi
cp "$ROOT/scripts/fix-grammar.sh" "$HOME/scripts/fix-grammar.sh"
cp "$ROOT/hammerspoon/init.lua" "$HOME/.hammerspoon/init.lua"
chmod 700 "$HOME/scripts/fix-grammar.sh" "$HOME/.config/fix-grammar"
printf 'Installed. Set GEMINI_API_KEY in ~/.config/fix-grammar/gemini.env (chmod 600), then reload Hammerspoon.\n'
