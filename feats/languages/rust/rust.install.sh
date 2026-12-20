#!/bin/bash

set -eo pipefail

# Load requirements
source /nvil/core/utils/feats.require.sh

# Install Runtime then get access to it with activate
mise use -g rust@latest && eval "$(~/.local/bin/mise activate bash)"

# Language server (mise, so it is on PATH without rustup), linter and formatter
mise use -g rust-analyzer@latest
rustup component add clippy rustfmt

# Fail the build early if the language server is not reachable
command -v rust-analyzer >/dev/null

# Cross-compilation targets: Linux, Windows and macOS (Intel + Apple Silicon)
rustup target add \
  x86_64-unknown-linux-gnu \
  x86_64-pc-windows-msvc \
  x86_64-apple-darwin \
  aarch64-apple-darwin

# Windows cross-build tooling (MSVC target via clang/lld from core)
cargo install cargo-xwin --locked

# Clean caches to reduce image size
rm -rf "${CARGO_HOME:-$HOME/.cargo}/registry" "${CARGO_HOME:-$HOME/.cargo}/git"
mise prune --yes && mise cache clean

# Helix language config
cat >> ~/.config/helix/languages.toml << 'EOF'
[[language]]
name = "rust"
auto-format = true
language-servers = ["rust-analyzer"]

[language-server.rust-analyzer.config]
check.command = "clippy"
EOF
