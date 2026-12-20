#!/bin/bash

set -eo pipefail

# Load requirements
source /nvil/core/utils/feats.require.sh

# Install Runtime then get access to it with activate
mise use -g python@latest && eval "$(~/.local/bin/mise activate bash)"

# Required dependencies (package manager, LSP, linter, formatter)
mise use -g uv@latest
mise use -g ruff@latest

# Clean caches to reduce image size
pip cache purge || true
mise prune --yes && mise cache clean

# Helix language config
cat >> ~/.config/helix/languages.toml << 'EOF'
[[language]]
name = "python"
auto-format = true
formatter = { command = "ruff", args = ["format", "--stdin-filename", "file.py", "-"] }
language-servers = ["ruff"]

[language-server.ruff]
command = "ruff"
args = ["server"]
EOF
