#!/bin/bash

# Description: Coding agent with the IDE wired in (fork of Pi).
# Repo Link: https://github.com/can1357/oh-my-pi

set -eo pipefail

source /nvil/core/utils/feats.require.sh

mise use -g github:can1357/oh-my-pi

# Clean caches
mise prune --yes && mise cache clean
