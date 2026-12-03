# claude-kit

Claude Code in a Docker sandbox for One Login developers. Models come through the **DI AI
gateway** rather than from Bedrock directly. The kit also adds the team conventions and shared
agent skills.

The gateway is [LiteLLM](https://docs.litellm.ai/) in front of Claude on Amazon Bedrock, EU
inference profiles only. Every developer has their own gateway key, tied to a team, so spend is
tracked per person and team and access can be switched off in seconds.

> **Status: firebreak proof of concept.** The gateway runs in the DI AI experiment account
> (`di-mobile-wallet-ai-coding-dev`) and is reachable only from GDS networks (VPN, BYOD VPN,
> ZScaler). See [govuk-one-login/mobile-ai-coding](https://github.com/govuk-one-login/mobile-ai-coding)
> `docs/plans/litellm-gateway-firebreak.md`.

## How it differs from a Bedrock kit

| | Bedrock direct | `claude-kit` |
|---|---|---|
| Credentials in the sandbox | AWS SSO session (device-code login inside the microVM) | **None.** Only a placeholder. |
| Where the real credential lives | Inside the sandbox (`~/.aws/sso/cache`) | Host keychain (`sbx secret set litellm`) |
| Network allow-list while Claude Code runs | Bedrock, SSO, STS, sign-in | The gateway host only |
| Network allow-list while the sandbox is created | The same | Also npm and GitHub, to install [agent skills](#agent-skills). Closed before Claude Code starts. |
| Spend and kill switch | AWS Budgets and CloudTrail, per account | Per person and team, in the gateway |
| Kit type | Full sandbox (own image and entrypoint) | v3 **mixin** on Docker's built-in `claude` agent |

## Quick start

1. Get a gateway key from a gateway admin. They run
   `scripts/gateway-admin create-key <you@digital.cabinet-office.gov.uk> --team <team>`.
2. Store it on your host. It never enters a sandbox:

   ```bash
   sbx secret set litellm          # paste the key when prompted
   # or, if it's already in your macOS Keychain:
   security find-generic-password -s litellm-ai-gateway -w | sbx secret set litellm
   ```

3. Allow kits from this registry (one-off):

   ```bash
   sbx settings set kit.allowedSources '["docker.io/","ghcr.io/govuk-one-login/"]'
   ```

4. Run Claude Code with the mixin:

   ```bash
   sbx run claude . --kit ghcr.io/govuk-one-login/ai-sandbox/claude-kit:latest
   ```

   Approve the `litellm` credential request when prompted. **Don't** bind an `anthropic`
   credential to this sandbox. If one is bound, Claude Code may sign in to claude.ai and send that
   token to the gateway instead of your gateway key.

In Claude Code, `/status` should show `Anthropic base URL: https://<gateway host>` and a model
such as `claude-sonnet-5-5`.

## Checking it works

- Inside the sandbox, `env | grep ANTHROPIC_AUTH_TOKEN` shows a placeholder, not your key.
- `ls ~/.claude/skills` lists the [shared skills](#agent-skills), and `/memory` in Claude Code
  shows the One Login conventions in the user memory (`~/.claude/CLAUDE.md`).
- Your spend goes up after a prompt. A gateway admin can check with
  `scripts/gateway-admin spend --user <you>`. You may be able to check yourself with the call
  below, though this hasn't been tested yet:

  ```bash
  curl -s https://<gateway host>/key/info -H "Authorization: Bearer <your key>" | jq '.info | {spend, max_budget, expires}'
  ```

## What the kit adds

Everything is set up once, when the sandbox is created, before Claude Code first starts. To pick
up a newer kit, changed skills or changed config, delete the sandbox and create it again.

1. **Gateway routing.** `ANTHROPIC_BASE_URL` and the model aliases point Claude Code at the
   gateway. The sbx proxy injects your `litellm` key as `Authorization: Bearer` on the gateway
   host only.
2. **Team conventions.** The One Login conventions (small commits, imperative commit messages,
   name the check that verifies a change) are added to `~/.claude/CLAUDE.md`. They're declared
   inline in `spec.yaml` (`agent-context`), because the sandbox writes that file itself.
3. **Agent skills.** Installed into `~/.claude/skills/`. See [Agent skills](#agent-skills).
4. **Personal overlay.** Your own config, applied last. See [Personal config](#personal-config).
5. **Telemetry off.** `DISABLE_TELEMETRY=1` and `CLAUDE_CODE_DISABLE_NONESSENTIAL_TRAFFIC=1`.

## Configuration

Kit args, set with `--kit-arg name=value`:

| Arg | Default | Purpose |
|-----|---------|---------|
| `gatewayHost` | `dd9q1qh5bfkpx.cloudfront.net` | Allow-list entry and key-injection domain |
| `gatewayUrl` | `https://dd9q1qh5bfkpx.cloudfront.net` | `ANTHROPIC_BASE_URL`. Must match `gatewayHost`. |
| `opusModel` / `sonnetModel` / `haikuModel` | `claude-opus-5-5` / `claude-sonnet-5-5` / `claude-haiku-5-5` | Gateway aliases for Claude Code's model tiers |
| `disableNonessentialTraffic` | `1` | Sets `CLAUDE_CODE_DISABLE_NONESSENTIAL_TRAFFIC` |
| `disableTelemetry` | `1` | Sets `DISABLE_TELEMETRY` |

Available gateway models: `claude-{opus,sonnet,haiku}-5-5` and `claude-opus-4-8`,
`claude-sonnet-4-6`, `claude-haiku-4-5`.

## Agent skills

Skills aren't committed to this kit. When the sandbox is created,
[Agent Manager](https://github.com/ai-agent-manager/agent-manager) installs the skills listed in
`files/home/claude-kit/shared/ai-skills.yml` into `~/.claude/skills/`. It pulls them from the
source repositories declared in the
[govuk-one-login/agent-skills](https://github.com/govuk-one-login/agent-skills) discovery
document. The defaults are `incremental-commits` and `typescript-development`.

- **Change the skill set**: edit the `skills:` list in `ai-skills.yml`. The agent-skills README
  lists what's available. So does the CLI's interactive menu:
  `npx -y @ai-agent-manager/cli@1.23.1 govuk-one-login/agent-skills` (without `--config`).
- **Add a new skill**: contribute it to one of the source repositories (marketplace layout,
  `skills/<name>/SKILL.md`), then add its name to `ai-skills.yml`.
- **Pinning**: the Agent Manager CLI version is pinned in `spec.yaml`. Skills come from the
  default branch of each source. To pin the discovery document to a branch or tag, change the
  remote in the install hook in `spec.yaml` to
  `https://github.com/govuk-one-login/agent-skills/tree/<ref>`.
- **Network**: npm and the GitHub hosts are allowed only in the network policy's *install* phase,
  which closes before Claude Code starts. The running agent can't reach them.
- **Troubleshooting**: a failed install doesn't stop the sandbox being created. It prints
  `claude-kit: shared agent skills were not installed` and Claude Code starts without the
  skills. Check `sbx policy log` for blocked hosts, then recreate the sandbox.

## Personal config

Personal config lives in `claude-kit/files/home/claude-kit/personal/`, which is gitignored.
Create it yourself:

```
claude-kit/files/home/claude-kit/personal/
└── .claude/     # for example your own skills/, agents/ or commands/
```

It's copied over `~/.claude/` after the shared skills are installed, so a personal skill with
the same name replaces the shared one.

The personal directory is only built into a sandbox you run from a local checkout
(`sbx run claude . --kit ./claude-kit`). The published image never contains it.

Don't put a `CLAUDE.md` in the overlay: the sandbox writes `~/.claude/CLAUDE.md` itself when it
starts Claude Code, so yours would be replaced.

## Local development

This is a **v3 source kit**. It's built by the `docker/sandbox-kit:3` BuildKit frontend rather than
packed by `sbx kit push`. `spec.yaml` holds the descriptor and its companion `spec.dockerfile`
copies `files/home/claude-kit/` into the image at `/opt/claude-kit/`.

```bash
# Validate (the frontend checks the descriptor)
docker buildx build -f claude-kit/spec.yaml claude-kit

# Run from source (sbx creates its kit builder sandbox on first use)
sbx run claude . --kit ./claude-kit
```

CI (`.github/workflows/publish-kit.yml`) detects `schemaVersion: "3"` and validates and publishes
with `docker buildx build`. v1 and v2 kits keep using `sbx kit validate` and `sbx kit push`.

## Troubleshooting

| Symptom | Likely cause |
|---------|--------------|
| `403 Forbidden` | You're not on a GDS network |
| `401` | No `litellm` secret, the credential wasn't approved, or the key is blocked or expired |
| `422 budget_exceeded` | Your key's or team's budget is used up |
| `/status` shows claude.ai or OAuth | An `anthropic` credential is bound. Recreate the sandbox without it. |
| Blocked domain errors | Run `sbx policy log`. While Claude Code runs, only the gateway host is allowed. |
| No skills in `~/.claude/skills` | The install hook failed. See [Agent skills](#agent-skills). |
