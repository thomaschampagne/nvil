#!/bin/bash

# Description: GitLab's official command line tool.
# Repo Link: https://gitlab.com/gitlab-org/cli

set -eo pipefail

source /nvil/core/utils/feats.require.sh

mise use -g glab

# Clean caches
mise prune --yes && mise cache clean
