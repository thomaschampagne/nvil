# `.nvil/` config folder migration — design

## Intent

Move the run-time configuration (`.env`, `.env.sample`, `.nvil.yaml`,
`justfile`) out of the repo root into a dedicated `.nvil/` folder, following
the already-working personal setup at `/home/smith/workspace/.nvil`. From a
user's point of view, all NVIL configuration lives in one place; the
workspace root stays clean and the repo root stays a template, not local state.

## Goals

- One config folder: tracked `.nvil/{justfile,.nvil.yaml,.env.sample}` and
  a local, gitignored `.nvil/.env` generated from the sample.
- The parent of `.nvil/` is the workspace: the compose file mounts `..` as
  `/home/smith/workspace` (as `.dev/*-dev.nvil.yaml` already do).
- `just` works both as `cd .nvil && just connect` and as
  `just -f .nvil/justfile connect` from the workspace root.
- Docs read as a single user journey: download into `.nvil/`, edit
  `.nvil/.env`, launch. No root-level config files mentioned anywhere.

## Non-goals

- No personal settings from `/home/smith/workspace/.nvil` (personal git
  identity, `opencode.jsonc` mount, `nvil-full:dev` image).
- No genericising the hard-coded `/home/smith` container paths — they are
  the shipped image's user (`NVIL_USER=smith`) and out of scope here.
- No changes to `.dev/` dev compose files or image build scripts.
- No root shim justfile: a breaking move, documented once in the README.

## Approaches considered

1. **Clean move (picked).** `git mv` the three tracked files into `.nvil/`,
   migrate the local `.env` there, anchor every justfile path on
   `justfile_directory()`. One source of truth, no duplication.
2. **Move + root shim.** Root `justfile` delegating to `.nvil/justfile`.
   Rejected: two entry points to keep in sync for no user benefit once the
   README teaches `cd .nvil`.
3. **Keep root templates, add `.nvil/` only for local dev.** Rejected:
   duplicates the config and leaves the original problem (scattered
   root-level state) in place.

## Decisions (my calls, approved as "go for it")

- **Workspace mount:** hard-code `..` in `.nvil/.nvil.yaml`; drop the dead
  `NVIL_WORKSPACE_HOST_PATH` variable (it was set in the local `.env` but
  never referenced). The `.nvil/` location *is* the definition of the
  workspace: its parent.
- **Invocation:** justfile paths derive from `justfile_directory()`
  (`compose_file`, `init-env` checks/copies). `set dotenv-load` already
  resolves `.env` next to the justfile regardless of cwd (verified with
  just 1.60.0); `set dotenv-path` cannot use functions, so it is not used.
- **`.env.sample`:** unchanged content (already the generic template).
  Local `.env` migrates verbatim except the dead `NVIL_WORKSPACE_HOST_PATH`
  line is dropped.
- **`.gitignore`:** replace `.env*` / `!.env.sample` with
  `.nvil/.env` (the only generated file) — root `.env*` would also match
  `.nvil/.env.sample` at any depth. `.dev/.env` keeps its own rule.
- **Docs:** README Quick Start, Environment Variables table, Setup, and
  Project Structure rewritten around `.nvil/`; the env table gains the
  previously undocumented `NVIL_HOME_DATA_NAME`, `NVIL_SSH_ENABLED`, and
  `NVIL_SSH_PUBLIC_KEY`. Contributing skill's stale `cp .env.sample .env`
  pointed at the new location. AGENTS.md gains a `.nvil/` row.

## Verification

No podman/docker in this environment, so `podman compose config` is not
available. Verification is: `just --list` / `--evaluate` / `--dry-run`
from both directories, `yq` parse of the compose file, `git check-ignore`
for `.nvil/.env` vs `.nvil/.env.sample`, and a grep sweep proving no
root-level `.env.sample` / `.nvil.yaml` / `justfile` references remain
(except historical / `.dev/` paths).
