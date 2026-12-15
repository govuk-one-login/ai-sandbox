# ai-sandbox

Sandbox kits for GOV.UK One Login, published to GitHub Container Registry.

Each kit is a self-contained [Docker SBX kit](https://docs.docker.com/ai/sandboxes/) that configures a sandbox environment for a specific workflow.

## Available kits

| Kit | Description | Latest |
|-----|-------------|--------|
| [claude-kit](./claude-kit/) | Claude Code through the DI AI gateway (LiteLLM, Bedrock EU), with One Login conventions and shared skills. A v3 mixin for the built-in `claude` agent. | `ghcr.io/govuk-one-login/ai-sandbox/claude-kit:latest` |
| [junie-kit](./junie-kit/) | JetBrains Junie sandbox for One Login developers | `ghcr.io/govuk-one-login/ai-sandbox/junie-kit:latest` |
| [kiro-kit](./kiro-kit/) | Kiro sandbox for One Login developers | `ghcr.io/govuk-one-login/ai-sandbox/kiro-kit:latest` |
| [opencode-kit](./opencode-kit/) | opencode sandbox (OpenAI-compatible endpoint) for One Login developers | `ghcr.io/govuk-one-login/ai-sandbox/opencode-kit:latest` |

## Using a kit

```bash
# One-time setup: allow kits from this registry
sbx settings set kit.allowedSources '["docker.io/","ghcr.io/govuk-one-login/"]'

# Create a sandbox from the kit with access to <dir_1> and <dir_2>
# Note that this creates a sandbox from the current latest version, to update you need to delete the sandbox and recrate it
sbx create ghcr.io/govuk-one-login/ai-sandbox/kiro-kit:latest <dir_1> <dir_2> --name di-kiro

# Run an existing sandbox
sbx run --name di-kiro

# View and manage all sandboxes
sbx
```

[Sbx reference](https://docs.docker.com/reference/cli/sbx/)

## Shared agent skills

Skills (such as `incremental-commits`) don't live in this repo. Their canonical home is
[govuk-one-login/agent-skills](https://github.com/govuk-one-login/agent-skills). Kits install
the skills they need into the sandbox with
[Agent Manager](https://github.com/ai-agent-manager/agent-manager), as listed in each kit's
`files/home/<kit>/shared/ai-skills.yml`. See [docs/skills.md](./docs/skills.md).

To install shared skills into a coding assistant on the host (for example Kiro or Claude Code
running on your Mac against this repo):

```bash
npx -y @ai-agent-manager/cli@1.23.1 govuk-one-login/agent-skills
```

The interactive menu lists the available skills and asks where to install them. Skills
installed into this repo (`.kiro/`, `.claude/skills/`) are gitignored.

## Repository structure

```
.
├── kiro-kit/                  # Each kit lives in its own directory
│   ├── spec.yaml            # Kit specification
│   ├── .kit_version         # Semver — bump to trigger a release
│   ├── CHANGELOG.md         # Human-readable changelog (Keep a Changelog format)
│   ├── README.md            # Kit-specific docs (usage, config, agents)
│   └── files/               # Files delivered into the sandbox
└── .github/workflows/
    └── publish-kit.yml      # CI: validate on PR, publish on merge when version changes
```

## Contributing

### Adding or modifying a kit

1. Make your changes in the kit's directory
2. Open a PR — CI will validate the kit structure
3. Merge to main

If your change doesn't require a new release (e.g. updating docs), just merge. The publish step only runs when `.kit_version` has been bumped to a version that hasn't been tagged yet.

### Releasing a new version

1. Bump the version in `<kit>/.kit_version` (semver: `MAJOR.MINOR.PATCH`)
2. Update `<kit>/CHANGELOG.md` with what changed
3. Merge to main

CI will automatically:
- Validate the kit
- Push to `ghcr.io/govuk-one-login/ai-sandbox/<kit>:<version>` and `:latest`
- Tag the commit as `<kit>/v<version>`
- Create a GitHub Release with auto-generated notes

### Local development

```bash
# Validate a kit
sbx kit validate kiro-kit

# Run from local directory (no publish needed)
sbx run di-kiro . --kit kiro-kit
```
