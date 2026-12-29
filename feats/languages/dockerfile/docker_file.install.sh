#!/bin/bash

set -eo pipefail

# Load requirements
source /nvil/core/utils/feats.require.sh

# Install dockerfile LSP
npm add -g -y dockerfile-language-server-nodejs
npm cache verify

# Install yaml formatter
dprint add --global dockerfile

# Add Mitos language config
cat >>~/.config/mitos/languages.toml <<'EOF'
[[language]]
name = "dockerfile"
formatter = { command = "dprint", args = ["fmt", "--stdin", "dockerfile"] }
auto-format = true
EOF
