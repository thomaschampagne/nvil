#!/bin/bash

# Description: GitHub's official command line tool.
# Repo Link: https://github.com/cli/cli

set -eo pipefail

source /nvil/core/utils/feats.require.sh

mise use -g gh

# Clean caches
mise prune --yes && mise cache clean
