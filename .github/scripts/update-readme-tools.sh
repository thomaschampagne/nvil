#!/bin/bash

# Regenerate the "Available Tools in Full Flavor" table in README.md
# from `nvil --list --format=markdown` executed inside a built nvil image.

set -eo pipefail

START_MARKER="<!-- nvil-tools:start -->"
END_MARKER="<!-- nvil-tools:end -->"

cd "$(dirname "$0")/../.."

image="localhost/nvil-full-dev:latest"
readme="README.md"
runner=""
nvil_bin="nvil"

usage() {
  cat <<'EOF'
Usage: $0 [--image IMAGE] [--readme PATH] [--runner RUNNER] [--nvil-bin PATH] [--help]

  --image IMAGE       nvil full image to read the package list from (default: localhost/nvil-full-dev:latest)
  --readme PATH       README to update (default: README.md)
  --runner RUNNER     Container runner to use (podman or docker). Default: podman if available, otherwise docker
  --nvil-bin CMD      nvil command inside the image, run from an interactive zsh so PATH includes mise/brew (default: nvil)
  --help              Show this help message
EOF
}

while [ "$#" -gt 0 ]; do
  case "$1" in
  --image=*) image="${1#*=}" ;;
  --image)
    image="$2"
    shift
    ;;
  --readme=*) readme="${1#*=}" ;;
  --readme)
    readme="$2"
    shift
    ;;
  --runner=*) runner="${1#*=}" ;;
  --runner)
    runner="$2"
    shift
    ;;
  --nvil-bin=*) nvil_bin="${1#*=}" ;;
  --nvil-bin)
    nvil_bin="$2"
    shift
    ;;
  --help)
    usage
    exit 0
    ;;
  *)
    echo "Unknown option: $1" >&2
    usage >&2
    exit 1
    ;;
  esac
  shift
done

if [ -z "$runner" ]; then
  if command -v podman >/dev/null 2>&1; then
    runner="podman"
  else
    runner="docker"
  fi
fi

if [ "$(grep -c -F "$START_MARKER" "$readme")" -ne 1 ] || [ "$(grep -c -F "$END_MARKER" "$readme")" -ne 1 ]; then
  echo "Error: $readme must contain exactly one '$START_MARKER' and one '$END_MARKER'" >&2
  exit 1
fi

tmp_dir="$(mktemp -d)"
trap 'rm -rf "$tmp_dir"' EXIT

eol=""
if grep -q $'\r' "$readme"; then
  eol=$'\r'
fi

echo "Listing packages from $image with $runner..."
"$runner" run --rm --entrypoint zsh "$image" -ic "$nvil_bin --list --format=markdown" 2>/dev/null |
  sed -n '/^| Scope /,/^Total: /p' >"$tmp_dir/tools.md"

if [ ! -s "$tmp_dir/tools.md" ]; then
  echo "Error: nvil returned no markdown output" >&2
  exit 1
fi

awk -v start="$START_MARKER" -v end="$END_MARKER" -v list="$tmp_dir/tools.md" -v eol="$eol" '
  { line = $0; sub(/\r$/, "", line) }
  line == start {
    print $0
    while ((getline row < list) > 0) print row eol
    close(list)
    skip = 1
    next
  }
  line == end { skip = 0 }
  !skip { print }
' "$readme" >"$tmp_dir/readme.md"

mv "$tmp_dir/readme.md" "$readme"
echo "Updated $readme"
