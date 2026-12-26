# OpenCode Agents

Curated subagents for [OpenCode](https://opencode.ai) (v2), ported from
[VoltAgent/awesome-claude-code-subagents](https://github.com/VoltAgent/awesome-claude-code-subagents)
(MIT License). IDs are path-derived (`<area>/<name>`).

Agents run as `subagent`s, inherit the session model and permissions (none
pins a provider-specific model), and are invoked by asking the primary agent,
e.g.: *"Use the quality/code-reviewer subagent to review my current changes."*

Bodies keep the upstream domain content verbatim; VoltAgent-only
orchestration scaffolding (context-manager queries, inter-agent JSON status
blocks) was removed so they behave as OpenCode subagents.

## Where they live

This directory (`agents/`) is the single source of truth, shipped with the
opencode feature — container-only by design:

- `opencode.install.sh` copies `agents/` to `~/.config/opencode/agents/` at
  image build time — OpenCode's global agent location — so every project
  inside the NVIL container sees them.
- The repo does not expose them project-locally (no `.opencode/agents/`);
  on a host outside the container, copy this directory to
  `~/.config/opencode/agents/` if you want them there too.

## Agents

| Agent ID | Area | Upstream source |
|----------|------|-----------------|
| `software-development/backend-developer` | Software development | `categories/01-core-development/backend-developer.md` |
| `software-development/frontend-developer` | Software development | `categories/01-core-development/frontend-developer.md` |
| `software-development/fullstack-developer` | Software development | `categories/01-core-development/fullstack-developer.md` |
| `software-development/api-designer` | Software development | `categories/01-core-development/api-designer.md` |
| `devsecops/devops-engineer` | DevSecOps | `categories/03-infrastructure/devops-engineer.md` |
| `devsecops/deployment-engineer` | DevSecOps | `categories/03-infrastructure/deployment-engineer.md` |
| `devsecops/docker-expert` | DevSecOps | `categories/03-infrastructure/docker-expert.md` |
| `devsecops/kubernetes-specialist` | DevSecOps | `categories/03-infrastructure/kubernetes-specialist.md` |
| `devsecops/terraform-engineer` | DevSecOps | `categories/03-infrastructure/terraform-engineer.md` |
| `devsecops/sre-engineer` | DevSecOps | `categories/03-infrastructure/sre-engineer.md` |
| `quality/code-reviewer` | Quality | `categories/04-quality-security/code-reviewer.md` |
| `quality/qa-expert` | Quality | `categories/04-quality-security/qa-expert.md` |
| `quality/test-automator` | Quality | `categories/04-quality-security/test-automator.md` |
| `quality/performance-engineer` | Quality | `categories/04-quality-security/performance-engineer.md` |
| `quality/accessibility-tester` | Quality | `categories/04-quality-security/accessibility-tester.md` |
| `security/security-auditor` | Security | `categories/04-quality-security/security-auditor.md` |
| `security/penetration-tester` | Security | `categories/04-quality-security/penetration-tester.md` |
| `security/security-engineer` | Security | `categories/03-infrastructure/security-engineer.md` |
| `security/compliance-auditor` | Security | `categories/04-quality-security/compliance-auditor.md` |
| `ux-ui/ui-designer` | UX & UI | `categories/01-core-development/ui-designer.md` |
| `ux-ui/design-bridge` | UX & UI | `categories/01-core-development/design-bridge.md` |
| `ux-ui/ux-researcher` | UX & UI | `categories/08-business-product/ux-researcher.md` |
| `ux-ui/ux-microcopy-reviewer` | UX & UI | `categories/08-business-product/ux-microcopy-reviewer.md` |
| `ux-ui/ui-ux-tester` | UX & UI | `categories/04-quality-security/ui-ux-tester.md` |

## Skills

This directory (`skills/`) is the single source of truth for globally installed
OpenCode skills, shipped with the opencode feature — container-only by design:

- `opencode.install.sh` copies `skills/` to `~/.config/opencode/skills/` at
  image build time — OpenCode's global skills location — so every project
  inside the NVIL container sees them.

| Skill | What it does |
|-------|--------------|
| `caveman` | Ultra-compressed response mode (lite/full/ultra) — cuts token usage while keeping technical accuracy |
| `conventional-commit` | Creates git commits following the Conventional Commits spec with this project's types, scopes, and rules |

## Source

Upstream: https://github.com/VoltAgent/awesome-claude-code-subagents (MIT).
Ported 2026-12-26. See `docs/superpowers/specs/2026-12-26-opencode-agents-design.md`.