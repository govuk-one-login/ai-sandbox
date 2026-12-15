# claude-kit

Claude Code in a Docker sandbox for One Login developers. Models come through the **DI AI
gateway** rather than from Bedrock directly. The kit also adds the team conventions and shared
agent skills.

The gateway is [LiteLLM](https://docs.litellm.ai/) in front of Claude on Amazon Bedrock, EU
inference profiles only. Every developer has their own gateway key, tied to a team, so spend is
tracked per person and team and access can be switched off in seconds.

The gateway is only reachable from GDS networks (VPN, BYOD VPN or ZScaler).

## How it differs from a Bedrock kit

| | Bedrock direct | `claude-kit` |
|---|---|---|
| Credentials in the sandbox | AWS SSO session (device-code login inside the microVM) | **None.** Only a placeholder. |
| Where the real credential lives | Inside the sandbox (`~/.aws/sso/cache`) | Host keychain (`sbx secret set litellm`) |
| Hosts the kit adds to the allow-list | Bedrock, SSO, STS, sign-in | The gateway host, plus AWS and Docker docs. Your [global sbx policy](#network) still applies on top. |
| Spend and kill switch | AWS Budgets and CloudTrail, per account | Per person and team, in the gateway |
| Kit type | Full sandbox (own image and entrypoint) | v3 **mixin** on Docker's built-in `claude` agent |

## Quick start

1. Get a gateway key and the gateway hostname from a gateway admin. The hostname isn't
   published in this repo or the kit, so save it in a kit args file on your machine:

   ```bash
   mkdir -p ~/.config
   cat > ~/.config/claude-kit.args <<'ARGS'
   gatewayHost=<gateway host>
   gatewayUrl=https://<gateway host>
   ARGS
   ```

2. Store the key on your host. It never enters a sandbox:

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
   sbx run claude . --kit ghcr.io/govuk-one-login/ai-sandbox/claude-kit:latest \
     --kit-args-file ~/.config/claude-kit.args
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
- Your spend goes up after a prompt. A gateway admin can check it for you. You may be able to
  check yourself with the call below, though this hasn't been tested yet:

  ```bash
  curl -s https://<gateway host>/key/info -H "Authorization: Bearer <your key>" | jq '.info | {spend, max_budget, expires}'
  ```

## What the kit adds

Everything is set up when the sandbox is created, before Claude Code first starts. To pick up a
newer kit or changed config, delete the sandbox and create it again.

1. **Gateway routing.** `ANTHROPIC_BASE_URL` and the model aliases point Claude Code at the
   gateway. The sbx proxy injects your `litellm` key as `Authorization: Bearer` on the gateway
   host only.
2. **Team conventions.** The One Login conventions (small commits, imperative commit messages,
   name the check that verifies a change) are added to `~/.claude/CLAUDE.md`. They're declared
   inline in `spec.yaml` (`agent-context`), because the sandbox writes that file itself.
3. **Agent skills.** Bundled into the kit and linked into `~/.claude/skills/`. See
   [Agent skills](#agent-skills).
4. **Personal overlay.** Your own config, applied last. See [Personal config](#personal-config).
5. **Telemetry off.** `DISABLE_TELEMETRY=1` and `CLAUDE_CODE_DISABLE_NONESSENTIAL_TRAFFIC=1`.

## Configuration

Kit args, set with `--kit-arg name=value` or one per line in a `--kit-args-file`
(`--kit-arg` wins):

| Arg | Default | Purpose |
|-----|---------|---------|
| `gatewayHost` | **Required** | Gateway hostname. Allow-list entry and key-injection domain. |
| `gatewayUrl` | **Required** | `ANTHROPIC_BASE_URL`, as `https://<gatewayHost>`. Must match `gatewayHost`. |
| `opusModel` / `sonnetModel` / `haikuModel` | `claude-opus-5-5` / `claude-sonnet-5-5` / `claude-haiku-5-5` | Gateway aliases for Claude Code's model tiers |
| `disableNonessentialTraffic` | `1` | Sets `CLAUDE_CODE_DISABLE_NONESSENTIAL_TRAFFIC` |
| `disableTelemetry` | `1` | Sets `DISABLE_TELEMETRY` |

Available gateway models: `claude-{opus,sonnet,haiku}-5-5` and `claude-opus-4-8`,
`claude-sonnet-4-6`, `claude-haiku-4-5`.

## Agent skills

Skills aren't committed to this kit. When the kit is **built**,
[Agent Manager](https://github.com/ai-agent-manager/agent-manager) fetches the skills listed in
`files/home/claude-kit/shared/ai-skills.yml` from the source repositories declared in the
[govuk-one-login/agent-skills](https://github.com/govuk-one-login/agent-skills) discovery
document (see `spec.dockerfile`). They're bundled into the kit image under
`/opt/claude-kit/skills/`, and the `agent-skill@1` entries in `spec.yaml` link them into
`~/.claude/skills/` in the sandbox. The defaults are `incremental-commits` and
`typescript-development`.

They're resolved at build time because Docker's built-in `claude` image has no Node to run
Agent Manager, and sbx mounts your host's shared skills store read-only over `~/.claude/skills`.
A side effect is that every sandbox from one kit version gets the same skills. To pick up newer
skills, publish a new kit version (or rebuild locally) and recreate the sandbox.

- **Change the skill set**: edit the `skills:` list in `ai-skills.yml` **and** the matching
  `agent-skill@1` entries in `spec.yaml`. The build fails if an entry has no `SKILL.md`. The
  agent-skills README lists what's available. So does the CLI's interactive menu:
  `npx -y @ai-agent-manager/cli@1.23.1 govuk-one-login/agent-skills` (without `--config`).
- **Add a new skill**: contribute it to one of the source repositories (marketplace layout,
  `skills/<name>/SKILL.md`), then add it as above.
- **Pinning**: the Node image and the Agent Manager CLI version are pinned in `spec.dockerfile`.
  Skills come from the default branch of each source. To pin the discovery document to a
  branch or tag, change the remote in `spec.dockerfile` to
  `https://github.com/govuk-one-login/agent-skills/tree/<ref>`.
- **Local builds are cached**: Docker caches the step that fetches the skills, so a local
  rebuild may keep old skills. Run `docker builder prune` to refetch. CI builds fresh.

## Personal config

### Personal skills

Put your own skills in your host's **shared skills store**:

```
~/Library/Application Support/com.docker.sandboxes/sandboxes/agent-skills/<skill-name>/SKILL.md
```

sbx makes this store available in every sandbox, at `~/.claude/skills` (read-only by default,
see `sbx create --help` for `--skills`). If a skill there has the same name as a shared one,
yours is used and the kit's is skipped.

### Other personal config

Other personal config lives in `claude-kit/files/home/claude-kit/personal/`, which is
gitignored. Create it yourself:

```
claude-kit/files/home/claude-kit/personal/
└── .claude/     # for example your own agents/ or commands/
```

It's copied over `~/.claude/` when the sandbox is created. A `skills/` folder in it is ignored,
because `~/.claude/skills` is read-only. Use the shared skills store above instead.

The personal directory is only built into a sandbox you run from a local checkout
(`sbx run claude . --kit ./claude-kit`). The published image never contains it.

Don't put a `CLAUDE.md` in the overlay: the sandbox writes `~/.claude/CLAUDE.md` itself when it
starts Claude Code, so yours would be replaced.

## Network

The kit adds these hosts to the sandbox's allow-list:

- the gateway host (`gatewayHost`)
- the AWS docs (`**.docs.aws.amazon.com`, `**.docs.aws.com`) and `docs.docker.com`

Kit rules add to your **global sbx policy**, which applies to every sandbox. sbx's default
global policy already allows common development hosts, such as GitHub and npm. Run
`sbx policy ls` to see the policies that apply, and `sbx policy log` to see what was allowed
or blocked.

## Local development

This is a **v3 source kit**. It's built by the `docker/sandbox-kit:3` BuildKit frontend rather than
packed by `sbx kit push`. `spec.yaml` holds the descriptor. Its companion `spec.dockerfile`
fetches the shared skills and copies them, with `files/home/claude-kit/`, into the image at
`/opt/claude-kit/`.

```bash
# Validate (the frontend checks the descriptor)
docker buildx build -f claude-kit/spec.yaml claude-kit

# Run from source (sbx creates its kit builder sandbox on first use)
sbx run claude . --kit ./claude-kit --kit-args-file ~/.config/claude-kit.args
```

Building and validating need no gateway address, because the required args are only resolved
when a sandbox is created. For `sbx kit validate`, pass the placeholder values in
`.github/kit-args/claude-kit.args`.

CI (`.github/workflows/publish-kit.yml`) detects `schemaVersion: "3"` and validates and publishes
with `docker buildx build`. v1 and v2 kits keep using `sbx kit validate` and `sbx kit push`.

## Troubleshooting

| Symptom | Likely cause |
|---------|--------------|
| `requires 2 arguments: gatewayHost … gatewayUrl` | Pass `--kit-args-file ~/.config/claude-kit.args`. See [Quick start](#quick-start). |
| `403 Forbidden` | You're not on a GDS network |
| `401` | No `litellm` secret, the credential wasn't approved, or the key is blocked or expired |
| `422 budget_exceeded` | Your key's or team's budget is used up |
| `/status` shows claude.ai or OAuth | An `anthropic` credential is bound. Recreate the sandbox without it. |
| Blocked domain errors | Run `sbx policy log`. See [Network](#network). |
| A shared skill is missing from `~/.claude/skills` | It's not in the `agent-skill@1` entries in `spec.yaml`, or a skill with the same name is in your shared skills store. See [Agent skills](#agent-skills). |
