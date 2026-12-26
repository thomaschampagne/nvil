#!/bin/bash

# Description: Fast and minimal modal text editor, a fork of Helix.
# Repo Link: https://github.com/mitos-editor/mitos

set -eo pipefail

source /nvil/core/utils/feats.require.sh

# Install mitos via mise (github backend: not in the mise registry)
mise use -g github:mitos-editor/mitos

# Execute script relatively where script is
cd "$(dirname "$0")"

# Copy default Mitos config to home config
mkdir -p ~/.config/mitos/
cp ./config.toml ~/.config/mitos/