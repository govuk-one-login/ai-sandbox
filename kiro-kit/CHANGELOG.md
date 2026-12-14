# Changelog

All notable changes to the One Login Kits will be documented in this file.

The format is based on [Keep a Changelog](https://keepachangelog.com/en/1.1.0/),
and this project adheres to [Semantic Versioning](https://semver.org/spec/v2.0.0.html).

## [0.4.0] - 2026-12-14

### Added

- Preinstalled linting and validation tools in the sandbox image:
  - `yamllint` 1.35.1 (YAML linter, via pip)
  - `shellcheck` (shell script linter, via apt)
  - `markdownlint-cli` 0.43.0 (Markdown linter, via npm — replaces mdl to
    avoid a Ruby dependency)
  - `container-structure-test` 1.19.3 (Google container image validator,
    arch-aware binary)
  - `trivy` 0.77.0 (vulnerability scanner, arch-aware binary)
- `python3-venv` apt package, fixing broken `python3 -m venv` in the sandbox
- Network allow list entries for GitHub release binary downloads
  (`objects.githubusercontent.com`), trivy vulnerability DB (`ghcr.io`,
  `pkg-containers.githubusercontent.com`)

## [0.3.0] - 2026-12-14

### Added

- `implementer` agent (`claude-sonnet-5.5`) that implements an approved plan with
  minimal edits and targeted validation
- `working-rules` steering: always-on baseline (scope, validation evidence,
  dependency/lockfile review, no real personal data)
- `handover` prompt for starting a fresh chat with a short summary

### Changed

- Agent system prompts moved from `steering/` to `prompts/`. Everything in
  `steering/` is loaded into every session, so the planner, explainer and
  self-improve prompts were being loaded even when unused. The identical
  `prompts/` copies already existed; the duplicates in `steering/` are removed.
  Existing sandboxes keep the old `~/.kiro/steering` copies until recreated
- `self-improve` prompt now documents the `prompts/` folder
- `code-planner`, `code-explainer` and `self-improve` now use `claude-opus-5.5`
  (2.0x credits) instead of `claude-opus-4.6` (2.2x)

### Fixed

- Personal overlays (`personal/.kiro` and `personal/.aws/config`) are now applied
  before the agent skills install. Previously a failing skills install (e.g. a
  GitHub 403 from an over-long-lived fine-grained PAT) stopped the later startup
  steps, so personal AWS profiles were silently not delivered

## [0.2.1] - 2026-11-11

### Fixed

- Added `eu-west-2.signin.aws` to the network allow list; without it the auth device flow hangs

### Added

- AWS SSO profile support in the sandbox:
  - Shared `~/.aws/config` delivered from
    `files/home/kiro-kit/shared/.aws/config`, containing the generic
    `[sso-session uk-digital-identity]` block only (no account-specific data)
  - Startup command copies the shared AWS config into `~/.aws`
  - Startup command appends a personal AWS config (if present) from
    `kiro-kit/personal/.aws/config` on top of the shared SSO session, so
    account-specific `[profile ...]` blocks stay out of this public repo
  - `portal.sso.eu-west-2.amazonaws.com` and `sts.eu-west-2.amazonaws.com`
    added to the network allow list (SSO credential retrieval + STS)
- README section documenting how to add SSO profiles via the gitignored
  personal config folder

## [0.2.0] - 2026-11-04

### Added

Two new agent manager skills
  - incremental-commits
  - typescript-development

## [0.1.3] - 2026-11-03

### Breaking

- rename di-kit -> kiro-kit

### Added

- Skills conventions documentation (`docs/skills.md`)
- `dependabot-pr-review` skill (v1.0.0), installed at sandbox startup from
  [govuk-one-login/agent-skills](https://github.com/govuk-one-login/agent-skills)
  via [Agent Manager](https://github.com/ai-agent-manager/agent-manager) —
  skill set declared in `files/home/kiro-kit/shared/ai-skills.yml`
- Kiro hardening config: `etc/kiro/managed-settings.json` and
  `.kiro/settings/` (`.kiroignore`, `permissions.yaml`)
- GitHub API hosts to the network allow list (required for skill installs)

### Changed

- Agent skills are no longer committed to the kit — the single canonical copy
  lives in the agent-skills repo and is installed at startup
- Required permissions and `sbx secret` setup for skills moved from the
  removed `skills/README.md` into the kit README
- README and self-improve prompt updated for the kiro-kit paths

### Fixed

- Startup config copy paths still pointed at `/home/agent/di-kit/` after the
  rename, so shared config was not being copied

## [0.1.2] - 2026-10-01

### Changed

  - Updated kit network allow list to use Kiro eu-central-1 regions rather than us-east-1 because the Kiro instance was migrated

## [0.1.1] - 2026-07-016

### Added

- NPM to the allowlist to grant access to needed dependencies
- Folder .idea/ to .gitignore

## [0.1.0] - 2026-07-09

### Added

- Initial kit with Kiro sandbox configuration
- Shared Kiro agents: code-explainer, code-planner, self-improve, shakespeare-example
- Personal config overlay support (gitignored)
- AWS IAM Identity Center SSO integration
- Network allowlist for Kiro, AWS, and PyPI endpoints
- CI workflow to validate and publish kit to ghcr.io

