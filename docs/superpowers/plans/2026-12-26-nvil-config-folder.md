# `.nvil/` Config Folder Migration Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** Move `.env`, `.env.sample`, `.nvil.yaml`, and `justfile` from the repo root into `.nvil/`, and rewrite the docs around that single config folder.

**Architecture:** Tracked templates live in `.nvil/`; the local `.nvil/.env` is generated from the sample and gitignored. The compose file mounts `..` (the parent, i.e. the workspace). The justfile anchors all paths on `justfile_directory()` so it works from inside `.nvil/` or via `-f .nvil/justfile` from the workspace root.

**Tech Stack:** just 1.60.0, podman compose (YAML), Markdown docs. No podman/docker in this environment — verify with `just`, `yq`, and `git check-ignore` only.

**Spec:** `docs/superpowers/specs/2026-12-26-nvil-config-folder-design.md`

## Global Constraints

- Breaking move: no root shim justfile, no root config files left behind.
- Do not copy personal settings from `/home/smith/workspace/.nvil` (git identity, `opencode.jsonc` mount, `:dev` image).
- Keep hard-coded `/home/smith` container paths unchanged.
- `.env.sample` content unchanged; local `.env` migrates verbatim except dropping the dead `NVIL_WORKSPACE_HOST_PATH` line.
- No changes to `.dev/`, `flavors/`, `core/`, or `nvil.img.make.sh`.

## Review Focus

- `just` invoked from the workspace root with `-f .nvil/justfile` must still find `.nvil/.env` and create it from `.nvil/.env.sample` — tested in Task 2.
- Compose relative paths (`env_file: .env`, `..` mount) resolve relative to the compose file's directory, not the cwd — asserted by `yq` inspection in Task 2; live `podman compose config` unavailable here.
- `.nvil/.env.sample` must not be gitignored while `.nvil/.env` must be — tested in Task 3.
- README Quick Start URLs must match the new `.nvil/` paths on GitHub — grepped in Task 4.

---

### Task 1: Move the files and fix the compose mount

**Files:**
- Move: `.nvil.yaml` → `.nvil/.nvil.yaml`, `justfile` → `.nvil/justfile`, `.env.sample` → `.nvil/.env.sample`
- Move (untracked): `.env` → `.nvil/.env`
- Modify: `.nvil/.nvil.yaml` (mount `..`, comment), `.nvil/.env` (drop dead var)

**Interfaces:**
- Produces: `.nvil/.nvil.yaml` with `..:/home/smith/workspace`, `env_file: - .env`.

- [ ] **Step 1: Move tracked files**

```bash
mkdir -p .nvil
git mv .nvil.yaml .nvil/.nvil.yaml
git mv justfile .nvil/justfile
git mv .env.sample .nvil/.env.sample
git mv .env .nvil/.env  # untracked + ignored: plain mv works the same
```

- [ ] **Step 2: Fix the workspace mount in `.nvil/.nvil.yaml`**

Change `- .:/home/smith/workspace` to `- ..:/home/smith/workspace`, with a comment above it: `# Parent directory of .nvil/ — your workspace, mounted at /home/smith/workspace`. Leave `env_file: - .env` (relative to the compose file).

- [ ] **Step 3: Drop the dead variable from `.nvil/.env`**

Remove the `NVIL_WORKSPACE_HOST_PATH` comment + line; keep every other value verbatim.

- [ ] **Step 4: Verify**

Run: `yq '.services.nvil.volumes' .nvil/.nvil.yaml` and `git status --short`
Expected: `..` mount present; renames show as `R` (tracked) and `.nvil/.env` absent from status (ignored).

### Task 2: Make the justfile cwd-independent

**Files:**
- Modify: `.nvil/justfile`

**Interfaces:**
- Consumes: `.nvil/.nvil.yaml`, `.nvil/.env.sample` from Task 1.
- Produces: `config_dir := justfile_directory()`, `compose_file := config_dir + "/.nvil.yaml"`; `init-env` uses `{{config_dir}}/.env` / `{{config_dir}}/.env.sample`.

- [ ] **Step 1: Anchor paths on `justfile_directory()`**

Replace `compose_file := ".nvil.yaml"` with the two variables above; update `init-env` to test/copy `{{config_dir}}/.env` and `{{config_dir}}/.env.sample`. Keep `set dotenv-load` (just resolves `.env` next to the justfile — verified).

- [ ] **Step 2: Verify from both directories**

Run: `just --justfile .nvil/justfile --list`, `just --justfile .nvil/justfile --evaluate`, and from inside `.nvil/`: `just --list`, `just --dry-run init-env` (with `.nvil/.env` temporarily renamed away, then restore it).
Expected: same recipes and `compose_file` pointing at `.nvil/.nvil.yaml`; `init-env` recreates `.nvil/.env` from the sample.

### Task 3: Rescope `.gitignore`

**Files:**
- Modify: `.gitignore`

- [ ] **Step 1: Replace the root `.env*` rules**

New content:
```
.local
.nvil/.env
```
(`.dev/.env` already has its own rule in `.dev/.gitignore`.)

- [ ] **Step 2: Verify**

Run: `git check-ignore -v .nvil/.env; git check-ignore -v .nvil/.env.sample; git status --short`
Expected: first is ignored, second is NOT ignored and shows as tracked; `.nvil/.env` absent from status.

### Task 4: Rewrite docs around `.nvil/`

**Files:**
- Modify: `README.md` (Quick Start, Environment Variables, Setup/Lifecycle, Architecture diagram, Project Structure)
- Modify: `.opencode/skills/contributing/SKILL.md` (env section, line ~97)
- Modify: `AGENTS.md` (Key directories table)

- [ ] **Step 1: Quick Start**

Download into `.nvil/`:
```bash
cd /path/to/your-projects-workspace
mkdir -p .nvil
curl -fsSL https://raw.githubusercontent.com/thomaschampagne/nvil/main/.nvil/.nvil.yaml -o .nvil/.nvil.yaml
curl -fsSL https://raw.githubusercontent.com/thomaschampagne/nvil/main/.nvil/justfile -o .nvil/justfile
curl -fsSL https://raw.githubusercontent.com/thomaschampagne/nvil/main/.nvil/.env.sample -o .nvil/.env
vi .nvil/.env
cd .nvil && just connect
```
Note: `just -f .nvil/justfile connect` from the workspace root works too; `.nvil/`'s parent is mounted as the workspace, so keep all config inside `.nvil/` and your projects in its parent.

- [ ] **Step 2: Environment Variables + Setup**

`cp .nvil/.env.sample .nvil/.env` (or `cd .nvil && cp .env.sample .env`); drop the `NVIL_WORKSPACE_HOST_PATH` row (parent of `.nvil/` is the workspace); add `NVIL_HOME_DATA_NAME`, `NVIL_SSH_ENABLED`, `NVIL_SSH_PUBLIC_KEY` rows. Replace the dangling "Create `.nvil.yaml`…" Setup text with: config lives in `.nvil/`, lifecycle commands run from there (or with `-f .nvil/justfile`).

- [ ] **Step 3: Architecture diagram + Project Structure**

Diagram: host side shows `.nvil/` folder. Tree: `.nvil/` containing `justfile`, `.nvil.yaml`, `.env.sample`, and (local, gitignored) `.env`; remove root entries.

- [ ] **Step 4: Contributing skill + AGENTS.md**

Contributing skill: `cp .nvil/.env.sample .nvil/.env` and say the env section is the user config in `.nvil/`. AGENTS.md: add `| '.nvil/' | User-facing config templates (compose, justfile, env sample) |`.

- [ ] **Step 5: Verify no stale references**

Run: `grep -rn --include='*.md' -E '(^|[^.a-zA-Z/])(\.env\.sample|\.nvil\.yaml|justfile)' README.md AGENTS.md .opencode/skills/contributing/SKILL.md | grep -v '\.nvil/'` — expect no root-level hits (`.dev/*-dev.nvil.yaml` uses the `-f .dev/...` form and is fine).

### Task 5: Final verification and commit

- [ ] **Step 1: Full check**

Run: `just --justfile .nvil/justfile --list && yq '.' .nvil/.nvil.yaml > /dev/null && git status --short && git diff --cached --stat`
Expected: recipes list, YAML parses, only the intended renames/edits are staged.

- [ ] **Step 2: Commit**

```bash
git add .nvil .gitignore README.md AGENTS.md .opencode/skills/contributing/SKILL.md docs/superpowers
git commit -m "refactor(config): move runtime config under .nvil/"
```
