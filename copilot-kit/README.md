# Copilot SBX Kit

[GitHub Copilot CLI](https://docs.github.com/en/copilot/concepts/agents/about-copilot-cli)
kit. Copilot runs in a sandbox instead of on your host, so it sees only the
directories you mount and only the network hosts the kit allows.

## Quick start

You need `sbx` installed and a GitHub account with Copilot enabled. Copilot
Business and Enterprise organisations may need to enable Copilot CLI by policy.

Copilot gets its own least-privilege token, a fine-grained personal access
token with only Copilot access. The sbx proxy holds the real token; the
sandbox only sees a placeholder.

### 1. One-time: allow kits from this registry

```bash
sbx settings set kit.allowedSources '["docker.io/","ghcr.io/govuk-one-login/"]'
```

### 2. One-time: create a Copilot-only token

At <https://github.com/settings/personal-access-tokens/new>:

- Resource owner: your personal account (not an organisation).
- Repository access: Public repositories.
- Account permissions: Copilot Requests (read-only is the only option, and is enough).
- No repository permissions. Short expiry.

Classic `ghp_` tokens do not work with Copilot CLI.

### 3. One-time: store it as an sbx secret

Run these one at a time. zsh does not treat `#` as a comment when pasting, and
copying from some renderers turns `'` and `"` into curly quotes, which end up in
the secret. Check the quotes before pressing Enter.

```bash
read -rs COPILOT_PAT
```

Paste the token at the silent prompt and press Enter. Then check it is 93
characters and store it, replacing the host to match your plan
(`api.business.githubcopilot.com`, `api.individual.githubcopilot.com` or
`api.enterprise.githubcopilot.com`):

```bash
echo ${#COPILOT_PAT}
printf %s "$COPILOT_PAT" | sbx secret set-custom --host api.github.com --host api.githubcopilot.com --host api.business.githubcopilot.com --env COPILOT_GITHUB_TOKEN --placeholder 'github_pat_{rand}' --value-stdin
unset COPILOT_PAT
```

sbx prints the placeholder (`github_pat_...`). It is not the token and is safe
to reuse. `sbx secret ls` should show the secret starting `github******`.
`*.githubcopilot.com` is not enough: `*` matches one label only, so it misses
`api.business.githubcopilot.com` and the proxy then passes requests through
without swapping in the token (401).

### 4. Create and run the sandbox

```bash
sbx create di-copilot . \
  --kit ghcr.io/govuk-one-login/ai-sandbox/copilot-kit:latest \
  --kit-arg copilot_token_placeholder=<placeholder from step 3> \
  --name di-copilot-<name>
sbx run --name di-copilot-<name>
```

The first argument (`di-copilot`) is the kit's agent name, not the sandbox name.

### Why the placeholder is passed as a kit argument

sbx does not set custom-secret variables in this sandbox by itself. Without
`COPILOT_GITHUB_TOKEN`, Copilot falls back to `GH_TOKEN`, which sbx sets when
you have a `github` service secret (`sbx secret set -g github`). That token
usually has no Copilot access, so Copilot fails with
`401 unauthorized: token authentication failed`. `GH_TOKEN` stays set for `gh`
and git, so a read-only repo token keeps working alongside.

Copilot's own shell tool hides `COPILOT_GITHUB_TOKEN` from the commands it
runs, so `echo $COPILOT_GITHUB_TOKEN` there prints nothing even when it is set.

### Alternative: `/login`

Without the kit argument, run `/login` and follow the device flow. This gives
an OAuth token for your whole account, saved in plain text under `~/.copilot/`
inside the sandbox (there is no keychain). `GH_TOKEN`, if set, overrides it.

### Troubleshooting

- `401 token authentication failed`: check `sbx policy log | grep di-copilot`.
  A Copilot host showing `forward-bypass` is not covered by the secret; add it
  with another `--host`.
- `400 Authorization header is badly formatted`: the stored value is wrong (for
  example curly quotes). `sbx secret ls` shows the first and last characters;
  store it again.

## What's in the sandbox

- Copilot CLI from Docker template 0.11.0, pinned by image digest. Auto-update and client telemetry
  are off.
- Its own Docker daemon, so tests that need containers (Testcontainers, docker
  compose, `sam local`) can run. It cannot see containers on your host.
  Pulling images needs Docker Hub, which is on the allow list, so the agent can
  pull any public image.
- Mouse capture is off (`--no-mouse`) so you can select and copy text in your
  terminal. Scroll with PgUp/PgDn. Remove the flag in `spec.yaml` if you prefer
  mouse scrolling.
- No AWS access and no skills.
- Network allow list: GitHub, the Copilot API and Docker Hub. See `spec.yaml`.
- These commands are denied for every session, even with `/allow-all`:
  `env`, `printenv`, `git push`, `terraform apply`, `terraform destroy`.
  They match command names, so Copilot can still read a single variable
  (`echo $GH_TOKEN`). Token variables only hold sbx placeholders, not real
  tokens. Commands you run yourself with `!` bypass these rules.

## Shared instructions

`files/home/copilot-kit/shared/.copilot/copilot-instructions.md` is copied to
`~/.copilot/copilot-instructions.md` at startup. It applies in every repo
without writing into it. Check it with `/instructions` in a new session
(changes need a new session).

Layering order: shared → personal → repo-level `.github/copilot-instructions.md`
or `AGENTS.md`. Copilot combines them with no precedence, so avoid conflicting rules.

## Custom agents

Copied to `~/.copilot/agents/`. Pick one with `/agent` or `copilot --agent <id>`.

| Agent | Use it to | Tools |
|-------|-----------|-------|
| `code-planner` | Write a GDS-style plan to `docs/plans/` | read, search, edit, execute |
| `implementer` | Carry out one task of an approved plan | read, search, edit, execute |
| `code-explainer` | Explain code and why it exists, using git history | read, search, execute |

Suggested workflow: `code-planner` → review the plan → `implementer` (one task,
stops at the checkpoint) → review the diff.

Copilot agents have no per-path or per-command limits. `code-planner` writing
only under `docs/plans/` and `code-explainer` staying read-only are prompt
wording, not enforced. The hard limits are the session-wide deny rules above.
Unknown tool names in agent frontmatter are silently ignored, so check `/agent`
after editing one. No `model` is set, so agents use your current model. To pin
one, add `model: <id>` using an ID from `/model`.

## Personal overrides

Put your own files in `files/home/copilot-kit/personal/.copilot/` (gitignored).
They are copied over the shared ones at startup, then the sandbox is
recreated to pick them up.

## Local development

```bash
sbx kit validate --offline copilot-kit
sbx create di-copilot . --kit ./copilot-kit --name di-copilot-ai-sandbox \
  --kit-arg copilot_token_placeholder=<placeholder>
sbx run --name di-copilot-ai-sandbox
```

Check `sbx policy log` for blocked hosts and remove allow-list entries that are
not used.
