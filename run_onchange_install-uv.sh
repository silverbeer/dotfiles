#!/bin/bash
# Installs the uv every SB Python project pins: the SB Python standard's
# [tool.uv] required-version (MT is the reference). Bump UV_VERSION together
# with MT; chezmoi re-runs this script whenever its content changes.
set -euo pipefail

UV_VERSION=0.14.0
UV="$HOME/.local/bin/uv"

if [ -x "$UV" ]; then
  current="$("$UV" --version | awk '{print $2}')"
  if [ "$current" = "$UV_VERSION" ]; then
    echo "uv $current already installed"
    exit 0
  fi
  echo "Updating uv $current -> $UV_VERSION"
  "$UV" self update "$UV_VERSION"
else
  echo "Installing uv $UV_VERSION from astral.sh"
  curl -LsSf "https://astral.sh/uv/$UV_VERSION/install.sh" | sh
fi

found="$(command -v uv || true)"
if [ -n "$found" ] && [ "$found" != "$UV" ]; then
  echo "warning: $found comes before $UV on PATH, so 'uv' is not $UV_VERSION" >&2
fi
