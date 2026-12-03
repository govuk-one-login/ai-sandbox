# ai-sandbox

Sandbox kits for GOV.UK One Login, published to GitHub Container Registry.

Each kit is a self-contained [Docker SBX kit](https://docs.docker.com/ai/sandboxes/) that configures a sandbox environment for a specific workflow.

## Available kits

| Kit | Description | Latest |
|-----|-------------|--------|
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

## Corporate proxy (Zscaler)

The kits fetch the Zscaler intermediate CA at sandbox creation time from the
corporate proxy itself, so no cert is committed to the repo. The first install
command extracts the CA from `files.pythonhosted.org`, confirms the issuer is
Zscaler, and registers it in the sandbox trust store before any other installs
run.
