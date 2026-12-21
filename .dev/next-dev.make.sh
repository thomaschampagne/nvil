#!/bin/bash

set -eo pipefail

# Execute script from root
cd "$(dirname "$0")/.."

# loading required dev to build
source ./.dev/.env

# Requires nvil-full-dev:latest (run .dev/full-dev.make.sh first)
sh nvil.img.make.sh --gh-token-file="$gh_token_file" --docker-file=./flavors/next.Dockerfile --image=nvil-next-dev:latest --arg-file=.dev/build-args.next.conf
