#!/bin/bash

# Description: Gitea and Forgejo (incl. Codeberg) command line tool.
# Repo Link: https://gitea.com/gitea/tea

set -eo pipefail

source /nvil/core/utils/feats.require.sh

mise use -g go@latest && eval "$(~/.local/bin/mise activate bash)"

go install code.gitea.io/tea@latest

# Clean caches
go clean -cache -modcache -testcache
mise prune --yes && mise cache clean
