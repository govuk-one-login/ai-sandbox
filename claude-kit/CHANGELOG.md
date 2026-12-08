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
- Network allow-list entries for the gateway host and the AWS and Docker docs
  (`**.docs.aws.amazon.com`, `**.docs.aws.com`, `docs.docker.com`)
- Required kit args for the gateway host and URL, so the published kit doesn't contain the
  gateway address, and optional args for the Opus, Sonnet and Haiku aliases (defaults: the 5.5
  models)
- One Login team conventions added to `~/.claude/CLAUDE.md`
- Shared agent skills (`incremental-commits`, `typescript-development`) fetched by Agent Manager
  from `govuk-one-login/agent-skills` when the kit is built, as listed in
  `files/home/claude-kit/shared/ai-skills.yml`, and linked into `~/.claude/skills` with
  `agent-skill@1`
- Gitignored personal overlay (`files/home/claude-kit/personal/.claude/`, except `skills/`),
  applied when the sandbox is created. Personal skills go in the host's shared skills store.
- Telemetry off by default (`DISABLE_TELEMETRY=1` and
  `CLAUDE_CODE_DISABLE_NONESSENTIAL_TRAFFIC=1`)
