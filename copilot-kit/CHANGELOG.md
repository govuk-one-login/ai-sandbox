# Changelog

All notable changes to the copilot-kit will be documented in this file.

The format is based on [Keep a Changelog](https://keepachangelog.com/en/1.1.0/),
and this project adheres to [Semantic Versioning](https://semver.org/spec/v2.0.0.html).

## [0.1.0] - 2026-12-14

### Added

- Initial release: run GitHub Copilot CLI (Docker template 0.11.0) in a sandbox with its own
  Docker daemon. Authenticate with a Copilot-only fine-grained token held by
  the sbx proxy (`--kit-arg copilot_token_placeholder`), or with `/login`.
- The sandbox can reach only GitHub, the Copilot API and Docker Hub. It has no
  AWS access, and client telemetry and auto-update are off. Mouse capture is
  off so you can copy text from the terminal.
- `env`, `printenv`, `git push`, `terraform apply` and `terraform destroy` are
  denied for every session.
- Shared One Login working rules are loaded in every repo from
  `~/.copilot/copilot-instructions.md`.
- Custom agents: `code-planner`, `implementer` and `code-explainer`.
- Add your own Copilot settings and instructions in a gitignored `personal/`
  directory.
