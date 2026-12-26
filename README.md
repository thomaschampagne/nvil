<div align="center">

<img src="logo.png" alt="NVIL Logo">

<i>A portable, containerized terminal-first development environment built on Rhel Family. <br/> Start coding immediately without configuring a new machine.</i>

![License](https://img.shields.io/badge/license-MIT-green)

</div>

# NVIL

<!--toc:start-->

- [NVIL](#nvil)
  - [Requirements](#requirements)
  - [Quick Start](#quick-start)
  - [Features](#features)
  - [NVIL vs Dev Containers](#nvil-vs-dev-containers)
  - [Architecture](#architecture)
  - [Usage](#usage)
    - [Configuration](#configuration)
    - [Lifecycle Commands](#lifecycle-commands)
  - [Build Your Own Flavor](#build-your-own-flavor)
  - [Available Tools in Full Flavor](#available-tools-in-full-flavor)
  - [Project Structure](#project-structure)
  - [Contributing](#contributing)
  - [License](#license)

<!--toc:end-->

## Requirements

| Tool                                    | Description       | Install                                                           |
| --------------------------------------- | ----------------- | ----------------------------------------------------------------- |
| [just](https://github.com/casey/just)   | Command runner    | `brew install just` / `cargo install just` / `scoop install just` |
| [podman](https://podman.io) (or docker) | Container runtime | [Install podman](https://podman.io/getting-started/installation)  |

### Windows / WSL

NVIL runs on WSL2. **Use the WSL-native `podman`, not the Windows `podman.exe`**
(Windows podman.exe runs a separate engine in its own VM — images built and
containers run there are invisible to WSL and vice versa).

- Enter WSL first (Windows Terminal → your WSL distro, or `wsl.exe`), then run all commands as on Linux.
- From a Windows shell (Git-Bash/MSYS), prefix with `wsl` to reach the WSL engine, e.g. `wsl podman images`. `nvil.img.make.sh` already re-routes itself into WSL2 automatically on Windows.
- Windows-only `podman machine` is not required by NVIL, but if you use it (e.g. to run `podman`/`podman-remote` from the Windows host), it **must be rootful** for images to sync properly between WSL2 and the Windows host:

```bash
# New machine:
podman machine init --rootful --now
# Existing machine:
podman machine set --rootful
podman machine stop
podman machine start
```

A rootful machine exposes `/run/podman/podman.sock`, which is what the Windows host (Podman Desktop / podman-remote) connects to for image sync the same socket `nvil.img.make.sh` relies on.

## Quick Start

```bash
cd /path/to/your-projects-workspace

# All NVIL configuration lives in one folder: .nvil/
# (its parent directory is your workspace — see below)
mkdir -p .nvil
curl -fsSL https://raw.githubusercontent.com/thomaschampagne/nvil/main/.nvil/.nvil.yaml -o .nvil/.nvil.yaml
curl -fsSL https://raw.githubusercontent.com/thomaschampagne/nvil/main/.nvil/justfile -o .nvil/justfile
curl -fsSL https://raw.githubusercontent.com/thomaschampagne/nvil/main/.nvil/.env.sample -o .nvil/.env.sample

# Make your personal config from the sample, then edit it
# (git identity, editor, timezone…)
cp .nvil/.env.sample .nvil/.env
vi .nvil/.env

# Launch
cd .nvil && just connect
```

You're in a fully configured dev environment. See [Usage](#usage) for details.

> **Where things live:** keep every NVIL file inside `.nvil/` — the compose
> file, the `justfile`, and your personal `.env` (never committed). Your
> projects stay in `.nvil/`'s parent directory, which is mounted into the
> container as `/home/smith/workspace`. From the workspace root, the
> equivalent launch is `just -f .nvil/justfile connect`.

## Features

- **Terminal-first workspace** - ZSH, Zellij multiplexer, Helix/Neovim, Yazi file manager, and keyboard-driven tools out of the box
- **Pre-built images** - No waiting for container builds; pull `ghcr.io/thomaschampagne/nvil-core` or `nvil-full` and go
- **Cross-project workspace** - Mount your entire projects directory, not just one repo at a time
- **Extensible via "feats"** - Add languages, runtimes, and tools via `dnf`, [mise](https://mise.jdx.dev/), or [Homebrew](https://brew.sh/)
- **Editor agnostic** - Works with any modal editor; connect your IDE via SSH to the container
- **95+ pre-configured tools** - Git, ripgrep, fzf, kubectl, trivy, lazygit, btop, and more

## NVIL vs Dev Containers

|            | Dev Containers                     | NVIL                                                            |
| ---------- | ---------------------------------- | --------------------------------------------------------------- |
| Scope      | Per-project (`.devcontainer.json`) | Per-project and **cross-project**, and **personal environment** |
| Editor     | VS Code / JetBrains only           | Any modal editor, or connect your IDE via SSH                   |
| Base image | Built from scratch each time       | Pre-built, layered on Fedora                                    |
| Workflow   | Attach to container per project    | Access all projects from your mounted workspace                 |

## Architecture

```text
┌─────────────────────────────────────────────────┐
│                   Your Host                     │
│  ┌─────────────┐     ┌──────────────────────┐   │
│  │  Projects   │     │   .nvil/             │   │
│  │  Directory  │ --> │   (.nvil.yaml, .env) │   │
│  └─────────────┘     └──────────────────────┘   │
│         ▲                      │                │
│         |                      ▼                │
│  ┌──────────────────────────────────────────┐   │
│  │       Container (Docker / Podman)        │   │
│  │  ┌────────────────────────────────────┐  │   │
│  │  │  Fedora Base (nvil-core)           │  │   │
│  │  │  ZSH · Zellij · Git · Core Tools   │  │   │
│  │  └────────────────────────────────────┘  │   │
│  │  ┌────────────────────────────────────┐  │   │
│  │  │  Flavor Layer (nvil-full)          │  │   │
│  │  │  Go · Node · Bun · k9s · Trivy ... │  │   │
│  │  └────────────────────────────────────┘  │   │
│  └──────────────────────────────────────────┘   │
└─────────────────────────────────────────────────┘
```

| Component          | Description                                                |
| ------------------ | ---------------------------------------------------------- |
| `core/`            | Base Fedora image with shell, git, editors                 |
| `feats/`           | Installable tool modules (languages, runtimes, tools, ...) |
| `flavors/`         | Dockerfiles that layer feats onto core                     |
| `nvil.img.make.sh` | Build script for custom images                             |

## Usage

### Configuration

Everything you configure lives in `.nvil/`: the compose file `.nvil.yaml`,
the `justfile`, and your personal `.env`. Your projects go in `.nvil/`'s
parent directory — that parent is mounted into the container as
`/home/smith/workspace`, so there is no workspace path to configure.

Create your `.env` from the sample (inside `.nvil/`, or from the workspace
root with the `.nvil/` prefix), then edit it:

```bash
cp .nvil/.env.sample .nvil/.env   # from the workspace root
# or: cd .nvil && cp .env.sample .env
```

Running `just connect` also creates `.nvil/.env` from the sample
automatically if it is missing, but edit it first so your git identity,
editor, and timezone are set on the first launch.

Defaults below are the values in `.env.sample` (what you get after `cp`).
If a variable is left unset, the compose file falls back to `nvil` for
`NVIL_CONTAINER_NAME` and `default-nvil-home-data` for `NVIL_HOME_DATA_NAME`.

| Variable                | Default                                    | Description                                        |
| ----------------------- | ------------------------------------------ | -------------------------------------------------- |
| `NVIL_CONTAINER_NAME`   | `nvil-sample-full`                         | Container name and hostname                        |
| `NVIL_IMAGE`            | `ghcr.io/thomaschampagne/nvil-full:latest` | Image to use                                       |
| `NVIL_HOME_DATA_NAME`   | `nvil-sample-home-data`                    | Name of the volume holding your home directory     |
| `NVIL_GIT_USER_NAME`    | `Smith Black`                              | Git user name                                      |
| `NVIL_GIT_USER_EMAIL`   | `smith.black@dev.local`                    | Git user email                                     |
| `NVIL_DEFAULT_EDITOR`   | `hx`                                       | Default editor (`hx`, `nvim`, etc.)                |
| `NVIL_SSH_ENABLED`      | `true`                                     | Start the SSH server (dropbear) at container start |
| `NVIL_SSH_PUBLIC_KEY`   | `~/.ssh/id_ed25519.pub`                    | Public key mounted as `~/.ssh/authorized_keys`     |
| `TZ`                    | `Europe/Paris`                             | Timezone                                           |

> **SSH:** the server only needs your *public* key (`NVIL_SSH_PUBLIC_KEY`,
> mounted as `~/.ssh/authorized_keys`). To connect, use your *private* key
> (no `.pub` suffix):
>
> ```bash
> ssh smith@localhost -p 2222 -i ~/.ssh/id_ed25519
> ```

### Lifecycle Commands

Run these from inside `.nvil/` (or prefix with `-f .nvil/justfile` from
the workspace root — see [Quick Start](#quick-start)):

```bash
cd .nvil

# Start and connect (uses WSL-native podman; podman machine auto-start only on Windows podman.exe)
just connect

# Stop (preserves container state)
just stop

# Destroy container
just delete
```

## Build Your Own Flavor

Use `flavors/full.Dockerfile` as a blueprint. Pick the feats you want, then build:

```bash
sh nvil.img.make.sh \
  --docker-file=./flavors/my-flavor.Dockerfile \
  --image=nvil-my-flavor:latest \
  --gh-token-file=./.dev/gh_token.secret
```

Add feats by copying install scripts into `feats/<category>/<name>/` and referencing them in your Dockerfile:

```dockerfile
COPY --parents --chown=${NVIL_USER}:${NVIL_USER} ./feats/tools/my-tool /nvil/.tmp/
```

Run `sh nvil.img.make.sh --help` for all options.

## Available Tools in Full Flavor

NVIL ships with many tools across core and pickable categories. View the full list inside a running container:

```bash
nvil --list
```

<!-- nvil-tools:start -->
| Scope  | Category        | Name                           | Version         | Description                                                            | Licence         | Manager    |
| ------ | --------------- | ------------------------------ | --------------- | ---------------------------------------------------------------------- | --------------- | ---------- |
| -      | -               | angular/cli                    | 22.3.2          | -                                                                      | -               | npm        |
| -      | -               | angular/language-server        | 22.3.4          | -                                                                      | -               | npm        |
| -      | -               | angular/language-service       | 22.3.4          | -                                                                      | -               | npm        |
| -      | -               | clang                          | 23.1.8          | Compile C, C++, and Objective-C source files. Can be used as a drop-in replacement for GCC. | -               | dnf        |
| -      | -               | corepack                       | 0.37.0          | Zero-runtime-dependency package acting as bridge between Node projects and their package managers. | -               | npm        |
| -      | -               | dropbear                       | 2026.95         | -                                                                      | -               | dnf        |
| -      | -               | git-crypt                      | 0.8.0           | -                                                                      | -               | dnf        |
| -      | -               | lld                            | 23.1.8          | -                                                                      | -               | dnf        |
| -      | -               | llvm                           | 23.1.8          | -                                                                      | -               | dnf        |
| check  | formatter       | [ruff](https://github.com/astral-sh/ruff) | 0.17.8          | Extremely fast Python linter and formatter                             | MIT             | mise       |
| check  | language        | [uv](https://github.com/astral-sh/uv) | 0.14.0          | Extremely fast Python package and project manager                      | MIT OR Apache-2.0 | mise       |
| check  | language-server | [rust-analyzer](https://github.com/rust-lang/rust-analyzer) | 2026-12-21      | Rust language server                                                   | MIT OR Apache-2.0 | mise       |
| core   | development     | [gcc](https://gcc.gnu.org/)    | 16.2.1          | GNU compiler collection                                                | GPL-3.0         | dnf        |
| core   | development     | [git](https://github.com/git/git) | 2.98.0          | Distributed version control system                                     | GPL-2.0         | dnf        |
| core   | development     | [helix](https://github.com/helix-editor/helix) | 25.07.1         | Post-modern modal text editor                                          | MPL-2.0         | mise       |
| core   | development     | [lazygit](https://github.com/jesseduffield/lazygit) | 0.69.0          | Simple terminal UI for git commands                                    | MIT             | mise       |
| core   | development     | [nano](https://www.nano-editor.org/) | 9.2             | Text editor. An enhanced pico clone                                    | GPL-3.0         | dnf        |
| core   | development     | [neovim](https://github.com/neovim/neovim) | 0.13.0          | Ambitious Vim-fork focused on extensibility and agility                | Apache-2.0      | mise       |
| core   | development     | [vim-enhanced](https://github.com/vim/vim) | 9.2.1514        | Vi IMproved, a programmer's text editor with enhanced features         | VIM             | dnf        |
| core   | filesystem      | [yazi](https://github.com/sxyazi/yazi) | 26.9.1          | Blazing fast terminal file manager written in Rust                     | MIT             | mise       |
| core   | font            | [jetbrains-mono-fonts](https://github.com/JetBrains/JetBrainsMono) | 2.304           | Monospaced font designed for developers by JetBrains                   | OFL-1.1         | dnf        |
| core   | formatter       | [dprint](https://github.com/dprint/dprint) | 0.67.2          | Pluggable and configurable code formatting platform written in Rust    | MIT             | mise       |
| core   | formatter       | [shfmt](https://github.com/mvdan/sh) | 3.15.0          | Shell parser, formatter, and interpreter                               | BSD-3-Clause    | mise       |
| core   | formatter       | [taplo](https://github.com/tamasfe/taplo) | 0.10.0          | TOML toolkit written in Rust                                           | MIT             | mise       |
| core   | language-server | [bash-language-server](https://github.com/bash-lsp/bash-language-server) | 5.8.1           | Bash language server using tree-sitter for parsing                     | MIT             | npm        |
| core   | language-server | [emmet-ls](https://github.com/aca/emmet-ls) | 0.4.2           | Emmet support for LSP-compatible editors                               | MIT             | npm        |
| core   | language-server | [marksman](https://github.com/artempyanykh/marksman) | 2026-12-18      | Language Server Protocol for Markdown                                  | MIT             | mise       |
| core   | language-server | [vscode-langservers-extracted](https://github.com/hrsh7th/vscode-langservers-extracted) | 4.10.0          | Extracted language servers from VSCode for HTML, CSS, and JSON         | MIT             | npm        |
| core   | language-server | [vscode-xml](https://github.com/redhat-developer/vscode-xml) | 0.31.0          | XML language server from VSCode                                        | EPL-2.0         | mise       |
| core   | language-server | [yaml-language-server](https://github.com/redhat-developer/yaml-language-server) | 2.0.0           | YAML language server with validation and completion                    | MIT             | npm        |
| core   | monitoring      | [btop](https://github.com/aristocratos/btop) | 1.4.7           | Resource monitor that shows CPU, memory, disks, network, and processes | Apache-2.0      | dnf        |
| core   | monitoring      | [fastfetch](https://github.com/fastfetch-cli/fastfetch) | 2.68.1          | Display information about your operating system, software, and hardware | MIT             | dnf        |
| core   | monitoring      | [strace](https://github.com/strace/strace) | 7.4             | Trace system calls and signals                                         | LGPL-2.1        | dnf        |
| core   | network         | [netcat](https://sourceforge.net/projects/netcat/) | 1.238           | Utility for managing network connections                               | GPL-2.0         | dnf        |
| core   | network         | [tcpdump](https://github.com/the-tcpdump-group/tcpdump) | 4.99.7          | Dump traffic on a network                                              | BSD-3-Clause    | dnf        |
| core   | network         | [traceroute](https://sourceforge.net/projects/traceroute/) | 2.1.6           | Trace the route IP packets take to a host                              | GPL-2.0         | dnf        |
| core   | network         | [wget2-wget](https://gitlab.com/gnuwget/wget2) | 2.3.0           | Non-interactive network downloader (wget2 variant)                     | GPL-3.0         | dnf        |
| core   | package-manager | [npm](https://github.com/npm/cli) | 12.2.3          | JavaScript and Node.js package manager                                 | Artistic-2.0    | npm        |
| core   | package-manager | [pnpm](https://github.com/pnpm/pnpm) | 12.31.0         | Fast, disk space efficient package manager                             | MIT             | pnpm       |
| core   | runtimes        | [node](https://github.com/nodejs/node) | 26.15.1         | Open-source, cross-platform JavaScript runtime environment             | MIT             | mise       |
| core   | security        | [nmap](https://github.com/nmap/nmap) | 7.92            | Network exploration tool and security/port scanner                     | Nmap            | dnf        |
| core   | security        | [openssl](https://github.com/openssl/openssl) | 4.0.4           | OpenSSL cryptographic toolkit                                          | Apache-2.0      | dnf        |
| core   | shell           | [zellij](https://github.com/zellij-org/zellij) | 0.46.2          | Pluggable terminal workspace, with terminal multiplexer as the base feature | MIT             | mise       |
| core   | shell           | [zsh](https://www.zsh.org/)    | 5.9.2           | Z SHell, a Bash-compatible command-line interpreter                    | MIT             | dnf        |
| core   | system          | [dos2unix](https://waterlan.home.xs4all.nl/dos2unix.html) | 7.5.7           | Convert text between DOS, UNIX, and Mac formats                        | BSD-2-Clause    | dnf        |
| core   | system          | [gzip](https://www.gnu.org/software/gzip/) | 1.14            | GNU compression utility                                                | GPL-3.0         | dnf        |
| core   | system          | [jq](https://github.com/jqlang/jq) | 1.8.2           | Lightweight and flexible command-line JSON processor                   | MIT             | dnf        |
| core   | system          | [rsync](https://github.com/WayneD/rsync) | 3.5.2           | Fast incremental file transfer utility                                 | GPL-3.0         | dnf        |
| core   | system          | [tree](https://gitlab.com/OldManProgrammer/unix-tree) | 2.3.1           | Display directories as trees                                           | GPL-2.0         | dnf        |
| core   | system          | [unzip](https://sourceforge.net/projects/infozip/) | 6.0             | Extract, test, and list ZIP files                                      | Info-ZIP        | dnf        |
| core   | system          | [wl-clipboard](https://github.com/bugaevc/wl-clipboard) | 2.3.0           | Command-line copy/paste utilities for Wayland                          | GPL-3.0         | dnf        |
| core   | system          | [xclip](https://github.com/astrand/xclip) | 0.13            | Command line interface to X selections (clipboard)                     | GPL-2.0         | dnf        |
| core   | system          | [xsel](https://github.com/kfish/xsel) | 1.2.1           | Access X clipboard from the command line                               | GPL-2.0         | dnf        |
| core   | system          | [yq](https://github.com/mikefarah/yq) | 4.53.3          | Lightweight and portable command-line YAML processor                   | MIT             | dnf        |
| pick   | ai              | [oh-my-pi](https://github.com/can1357/oh-my-pi) | 19.8.14         | Coding agent with the IDE wired in (fork of Pi)                        | MIT             | mise       |
| pick   | ai              | [opencode](https://github.com/anomalyco/opencode) | 2.6.7           | AI coding assistant for the terminal                                   | MIT             | mise       |
| pick   | ai              | [rtk](https://github.com/rtk-ai/rtk) | 1.4.0           | Terminal AI coding assistant                                           | MIT             | mise       |
| pick   | backups         | [restic](https://github.com/restic/restic) | 0.20.0          | Fast, secure, efficient backup program                                 | BSD-2-Clause    | mise       |
| pick   | development     | [delta](https://github.com/dandavison/delta) | 0.25.0          | A syntax-highlighting pager for git, diff, grep, and blame output      | MIT             | mise       |
| pick   | development     | [gh](https://github.com/cli/cli) | 2.108.0         | GitHub's official command line tool                                    | MIT             | mise       |
| pick   | development     | [glab](https://gitlab.com/gitlab-org/cli) | 1.141.0         | GitLab's official command line tool                                    | MIT             | mise       |
| pick   | development     | [hyperfine](https://github.com/sharkdp/hyperfine) | 2.0.0           | A command-line benchmarking tool                                       | Apache-2.0      | mise       |
| pick   | development     | [just](https://github.com/casey/just) | 1.60.0          | Just a command runner                                                  | CC0-1.0         | mise       |
| pick   | development     | [miniserve](https://github.com/svenstaro/miniserve) | 0.35.0          | For when you really just want to serve some files over HTTP right now  | MIT             | mise       |
| pick   | development     | [mitos](https://github.com/mitos-editor/mitos) | 0.3.0           | Fast and minimal modal text editor (Helix fork)                        | MPL-2.0         | mise       |
| pick   | development     | [serpl](https://github.com/yassinebridi/serpl) | 0.3.11          | A simple terminal UI for search and replace, ala VS Code               | MIT             | mise       |
| pick   | development     | [tokei](https://github.com/XAMPPRocky/tokei) | 15.0.0          | A program that displays statistics about your code                     | Apache-2.0      | brew       |
| pick   | development     | [tuicr](https://github.com/agavra/tuicr) | 0.31.0          | Terminal UI for code review with vim keybindings and GitHub PR integration | MIT             | mise       |
| pick   | devops          | [helm](https://github.com/helm/helm) | 4.3.3           | The package manager for Kubernetes                                     | Apache-2.0      | mise       |
| pick   | devops          | [k9s](https://github.com/derailed/k9s) | 0.60.0          | Kubernetes CLI to manage your clusters                                 | Apache-2.0      | mise       |
| pick   | devops          | [kubectl](https://github.com/kubernetes/kubernetes) | 1.38.0          | Kubernetes command-line tool                                           | Apache-2.0      | mise       |
| pick   | filesystem      | [7zip](https://github.com/ip7z/7zip) | 26.06           | File archiver with a high compression ratio                            | LGPL-2.1        | mise       |
| pick   | filesystem      | [bat](https://github.com/sharkdp/bat) | 0.27.0          | A cat clone with syntax highlighting and Git integration               | Apache-2.0      | mise       |
| pick   | filesystem      | [dua](https://github.com/Byron/dua-cli) | 3.2.0           | A tool to conveniently learn about the disk usage of directories, fast | MIT             | mise       |
| pick   | filesystem      | [duf](https://github.com/muesli/duf) | 0.9.1           | Disk Usage/Free Utility - a better df alternative                      | MIT             | mise       |
| pick   | filesystem      | [eza](https://github.com/eza-community/eza) | 0.23.5          | A modern replacement for ls                                            | EUPL-1.2        | mise       |
| pick   | filesystem      | [jdupes](https://github.com/jbruchon/jdupes) | 1.31.3          | A powerful duplicate file finder and an enhanced fork of fdupes        | MIT             | brew       |
| pick   | filesystem      | [rip2](https://github.com/MilesCranmer/rip2) | 0.9.7           | A safer, ergonomic alternative to rm                                   | GPL-3.0         | mise       |
| pick   | filesystem      | [tre](https://github.com/dduan/tre) | 0.4.0           | A modern alternative to the tree command                               | MIT             | mise       |
| pick   | formatter       | [prettier](https://github.com/prettier/prettier) | 3.10.3          | Opinionated code formatter for JavaScript, CSS, JSON, GraphQL, Markdown, YAML | MIT             | npm        |
| pick   | language        | [go](https://github.com/golang/go) | 1.27.5          | Open source programming language to build simple/reliable/efficient software | BSD-3-Clause    | mise       |
| pick   | language        | [python](https://github.com/python/cpython) | 3.15.3          | High-level, general-purpose programming language                       | PSF-2.0         | mise       |
| pick   | language        | [rust](https://github.com/rust-lang/rust) | 1.101.0         | Systems programming language focused on safety, speed and concurrency  | MIT OR Apache-2.0 | mise       |
| pick   | language        | [tslib](https://github.com/tslint-org/tslib) | 2.9.1           | TypeScript helper library for effective TypeScript                     | Apache-2.0      | npm        |
| pick   | language        | [typescript](https://github.com/microsoft/TypeScript) | 6.0.3           | Typed superset of JavaScript that compiles to plain JavaScript         | Apache-2.0      | npm        |
| pick   | language-server | [dockerfile-language-server-nodejs](https://github.com/rcjsuen/dockerfile-language-server-nodejs) | 0.15.0          | Dockerfile language server for syntax highlighting and validation      | MIT             | npm        |
| pick   | language-server | [typescript-language-server](https://github.com/typescript-language-server/typescript-language-server) | 6.1.0           | TypeScript/JavaScript language server using tsserver                   | MIT             | npm        |
| pick   | monitoring      | [bandwhich](https://github.com/imsnif/bandwhich) | 0.23.1          | Terminal bandwidth utilization tool                                    | MIT             | mise       |
| pick   | monitoring      | [procs](https://github.com/dalance/procs) | 0.14.12         | A modern replacement for ps written in Rust                            | MIT             | mise       |
| pick   | network         | [doggo](https://github.com/mr-karan/doggo) | 1.5.0           | Modern DNS client for humans                                           | GPL-3.0         | mise       |
| pick   | network         | [gping](https://github.com/orf/gping) | gping-v1.21.0   | Ping, but with a graph                                                 | MIT             | mise       |
| pick   | network         | [xh](https://github.com/ducaale/xh) | 0.26.3          | Friendly and fast tool for sending HTTP requests                       | MIT             | mise       |
| pick   | productivity    | [tlrc](https://github.com/tldr-pages/tlrc) | 1.13.1          | Official tldr client written in Rust                                   | MIT             | mise       |
| pick   | productivity    | [xan](https://github.com/medialab/xan) | 0.61.0          | Terminal multiplexer with batteries included                           | Unlicense       | mise       |
| pick   | runtimes        | [bun](https://github.com/oven-sh/bun) | 1.5.0           | Fast all-in-one JavaScript runtime and toolkit                         | MIT             | mise       |
| pick   | search          | [fd](https://github.com/sharkdp/fd) | 10.5.2          | A simple, fast and user-friendly alternative to find                   | Apache-2.0      | mise       |
| pick   | search          | [fzf](https://github.com/junegunn/fzf) | 0.76.0          | A command-line fuzzy finder                                            | MIT             | mise       |
| pick   | search          | [navi](https://github.com/denisidoro/navi) | 2.24.0          | An interactive cheatsheet tool for the command-line                    | Apache-2.0      | mise       |
| pick   | search          | [ripgrep](https://github.com/BurntSushi/ripgrep) | 16.0.0          | Recursively searches directories for a regex pattern while respecting your gitignore | Unlicense       | mise       |
| pick   | search          | [sd](https://github.com/chmln/sd) | 1.1.0           | Intuitive find and replace CLI (sed alternative)                       | MIT             | mise       |
| pick   | security        | [age](https://github.com/FiloSottile/age) | 1.4.0           | Simple, modern, and secure encryption tool                             | BSD-3-Clause    | mise       |
| pick   | security        | [grype](https://github.com/anchore/grype) | 0.124.0         | Vulnerability scanner for container images and filesystems             | Apache-2.0      | mise       |
| pick   | security        | [sops](https://github.com/getsops/sops) | 3.13.3          | Simple and flexible tool for managing secrets                          | MPL-2.0         | mise       |
| pick   | security        | [syft](https://github.com/anchore/syft) | 1.58.0          | Generate Software Bill of Materials (SBOM) from container images and filesystems | Apache-2.0      | mise       |
| pick   | security        | [trivy](https://github.com/aquasecurity/trivy) | 0.77.0          | Find and fix container misconfigurations, IaC issues, and vulnerabilities | Apache-2.0      | mise       |
| pick   | security        | [trufflehog](https://github.com/trufflesecurity/trufflehog) | 3.101.0         | Find and verify credentials in your codebase                           | AGPL-3.0        | mise       |
| pick   | shell           | [agg](https://github.com/asciinema/agg) | 1.9.0           | Asciicast to GIF converter                                             | GPL-3.0         | mise       |
| pick   | shell           | [asciinema](https://github.com/asciinema/asciinema) | 3.2.1           | Terminal session recorder, streamer and player                         | GPL-3.0         | mise       |
| pick   | shell           | [chezmoi](https://github.com/twpayne/chezmoi) | 2.75.0          | Manage your dotfiles across multiple diverse machines, securely        | MIT             | mise       |
| pick   | shell           | [glow](https://github.com/charmbracelet/glow) | 3.1.0           | Render markdown on the CLI, with pizzazz                               | MIT             | mise       |
| pick   | shell           | [grex](https://github.com/pemistahl/grex) | 1.4.6           | A command-line tool for generating regular expressions from test cases | Apache-2.0      | mise       |
| pick   | shell           | [lnav](https://github.com/tstack/lnav) | 0.14.1          | Log file navigator with format detection and color-coded output        | BSD-2-Clause    | mise       |
| pick   | shell           | [oh-my-posh](https://github.com/JanDeDobbeleer/oh-my-posh) | 33.4.4          | The most customisable and low-latency cross platform/shell prompt renderer | MIT             | mise       |
| pick   | shell           | [watchexec](https://github.com/watchexec/watchexec) | 2.9.1           | Execute commands when files change                                     | Apache-2.0      | mise       |
| pick   | shell           | [zoxide](https://github.com/ajeetdsouza/zoxide) | 0.11.0          | A smarter cd command. Supports all major shells                        | MIT             | mise       |
| pick   | system          | [hexyl](https://github.com/sharkdp/hexyl) | 0.17.0          | A command-line hex viewer                                              | Apache-2.0      | mise       |
| productivity | productivity    | [pomo](https://github.com/Bahaaio/pomo) | 1.2.1           | Terminal Pomodoro timer with TUI, ASCII art, notifications, statistics | MIT             | mise       |

Total: 117 packages
<!-- nvil-tools:end -->

## Project Structure

```
├── core/                   # Base image: bootstrap, entrypoint, core tools
├── feats/                  # Installable feature modules
│   ├── tools/              # CLI utilities
│   ├── languages/          # Language support (LSP, formatters)
│   ├── runtimes/           # Runtimes (Node, Bun, etc.)
│   └── frameworks/         # Framework-specific tooling
├── flavors/                # Dockerfiles that compose core + feats
├── .github/workflows/      # CI for building and publishing images
├── .nvil/                  # User-facing config (copy to your workspace)
│   ├── justfile            # Task runner for lifecycle commands
│   ├── .nvil.yaml          # Compose file (mounts .nvil/'s parent as workspace)
│   ├── .env.sample         # Environment template
│   └── .env                # Your personal config (local only, gitignored)
├── nvil.img.make.sh        # Image build script
└── .dev/                   # Local dev compose files
```

## Contributing

Contributions are welcome. To add a new tool:

1. Create an install script under `feats/<category>/<tool-name>/`
2. Add a `metadata.json` with tool info
3. Reference it in a flavor Dockerfile
4. Test by building the image

See [BACKLOG.md](BACKLOG.md) for planned work.

## License

MIT. See [LICENSE](LICENSE) for details.
