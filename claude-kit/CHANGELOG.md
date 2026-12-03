# Changelog

All notable changes to claude-kit will be documented in this file.

The format is based on [Keep a Changelog](https://keepachangelog.com/en/1.1.0/),
and this project adheres to [Semantic Versioning](https://semver.org/spec/v2.0.0.html).

## [0.1.0] - 2026-12-03

### Added

- v3 mixin for Docker's built-in `claude` agent that routes Claude Code through the DI AI gateway
  (LiteLLM, Claude on Bedrock EU inference profiles)
- Per-developer gateway key from the host secret `litellm`, injected by the sbx proxy as
  `Authorization: Bearer` on the gateway host only. The sandbox sees a placeholder.
- Network allow-list limited to the gateway host and the AWS and Docker docs
  (`**.docs.aws.amazon.com`, `**.docs.aws.com`, `docs.docker.com`) while Claude Code runs
- Kit args for the gateway URL and the Opus, Sonnet and Haiku aliases (defaults: the 5.5 models)
- One Login team conventions added to `~/.claude/CLAUDE.md`
- Shared agent skills (`incremental-commits`, `typescript-development`) installed at sandbox
  creation by Agent Manager from `govuk-one-login/agent-skills`, as listed in
  `files/home/claude-kit/shared/ai-skills.yml`. npm and GitHub are allowed only while these
  install hooks run.
- Gitignored personal overlay (`files/home/claude-kit/personal/.claude/`), applied after the
  shared config
- Telemetry off by default (`DISABLE_TELEMETRY=1` and
  `CLAUDE_CODE_DISABLE_NONESSENTIAL_TRAFFIC=1`)
