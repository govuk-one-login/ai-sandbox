# Using the Kiro sandbox with your own repository

Start with [Using a sandbox with your own repository](../../docs/user-guide.md) for the general approach to working with sandboxes, including secrets, network access and reviewing changes.

This guide covers the Kiro-specific setup, agents and permissions.

## Commits

The assistant can create local commits when asked. Each commit includes an `Assisted-by` trailer identifying the harness and model, so reviewers can see which changes were AI-assisted.

Plans are saved under `docs/plans/`.

## Preventing pushes

The kit's steering instructs the assistant not to push changes. The `self-improve` agent is also instructed never to commit or push.

These are instructions to the model, not enforced restrictions. The technical safeguards are explained in [What stops a push](../../docs/user-guide.md#what-stops-a-push).

The recommended GitHub token for `dependabot-pr-review` is read-only. See [GitHub access](#github-access-for-dependabot-pr-review) below.

## Creating the sandbox

Create a sandbox using the published Kiro kit:

```bash
sbx create ghcr.io/govuk-one-login/ai-sandbox/kiro-kit:latest <folder> [<folder> ...] --name di-kiro
sbx run --name di-kiro
```

You can mount one or more folders containing the repositories you want to work on.

## First start and login

When the sandbox starts, it checks whether you are signed in using `kiro-cli whoami`.

If you are not signed in, it starts the Kiro CLI login process with:

- **Licence:** `pro`
- **Identity provider:** `https://uk-digital-identity.awsapps.com/start/`
- **Region:** `eu-west-2`
- **Authentication:** Device flow

Open the URL shown in the terminal using your host browser and approve the code.

This signs you in to Kiro. It does not give the assistant AWS access. The shell permissions also deny `aws configure *`.

## Agents

Kiro provides several agents for different types of work. Switch between them using `/agent swap`.

| Agent | Purpose | What it can change |
|---|---|---|
| `default` | General development work | Files in mounted directories |
| `code-planner` | Break work into small, committable tasks | `docs/plans/**` only |
| `code-explainer` | Explain code and use Git history to understand why it exists | Primarily read-focused, with shell access |
| `self-improve` | Update the kit's steering and agent configuration based on your feedback | The kit's `.kiro/` directories only |
| `shakespeare-example` | Check that custom agents load correctly | Demonstration only |

### Planning work

The `code-planner` agent breaks an idea into manageable tasks.

Each task includes:

- The files expected to change.
- Commands for testing the change.
- A suggested commit message.
- A checkpoint for you to approve the next step.

It produces a plan but does not implement it.

### Improving the kit

The `self-improve` agent helps update the kit's configuration after you have identified something that needs correcting.

Because it edits the kit itself, you need to mount both your project and a checkout of the sandbox repository:

```bash
sbx run di-kiro /path/to/your/project /path/to/ai-sandbox --kit kiro-kit
```

The agent proposes changes and waits for your approval before writing them. It does not create commits.

### How steering works

Kiro CLI loads all files in `~/.kiro/steering/` into the default agent.

These files cover different responsibilities, including committing, explaining code, planning and improving the kit. This means the default agent receives instructions intended for several roles.

Where those instructions overlap, the intended behaviour is that the assistant may create local commits but should not push them.

## What the assistant can run

Shell access is controlled by `permissions.yaml` and `etc/kiro/managed-settings.json`.

| Permission | Commands |
|---|---|
| Allowed without asking | `checkov*`, `pre-commit run*`, `pytest*`, `tflint*`, `uv pip install -r*`, `uv venv*` |
| Requires approval | `uv run`, `curl`, `wget` |
| Denied | `terraform apply*`, `terraform destroy*`, `aws configure *`, `env*`, `printenv*` |

Commands that do not match an explicit rule follow Kiro's default permission behaviour.

Read approval prompts carefully. Commands such as `git push`, `gh pr merge` or repository-writing `gh api` calls are outside the intended use of this sandbox.

### Protecting local files

The kit includes a `.kiroignore` entry for:

```gitignore
**/.aws/
```

`.kiroignore` is enforced in the Kiro IDE and in Kiro CLI V3, but not in earlier CLI versions. The kit installs it as `~/.kiro/settings/.kiroignore`. Kiro's documentation names the global ignore file `~/.kiro/settings/kiroignore`, without the leading dot, so Kiro probably does not read the kit's file. Do not rely on it.

Mount only the directories the assistant needs. Avoid mounting directories containing AWS credentials, tokens or other sensitive files.

## Network access

The sandbox can access only the hosts allowed by `spec.yaml`.

| Purpose | Allowed hosts and services |
|---|---|
| Kiro | `kiro.dev`, `management.eu-central-1.kiro.dev`, `runtime.eu-central-1.kiro.dev` |
| Authentication | `uk-digital-identity.awsapps.com`, `oidc.eu-west-2.amazonaws.com`, `eu-west-2.signin.aws`, `cognito-identity.eu-central-1.amazonaws.com` |
| Documentation | AWS documentation, `docs.docker.com` |
| Packages | `pypi.org`, `files.pythonhosted.org`, `registry.npmjs.org`, Maven Central, Gradle, Terraform Registry |
| GitHub | `github.com`, `api.github.com`, `codeload.github.com`, `raw.githubusercontent.com`, `release-assets.githubusercontent.com` |

GitHub HTTPS access is needed to download skills and dependencies.

This access does not distinguish reading from writing. If suitable credentials are available, the same connection could be used to push code.

Keep write-capable credentials out of the sandbox to maintain the intended restriction.

## Skills

The kit installs three skills into `~/.kiro/skills/` when the sandbox starts.

| Skill | Purpose | GitHub token required? |
|---|---|---|
| `incremental-commits` | Create small, reviewable local commits | No |
| `typescript-development` | Apply the stack's TypeScript conventions | No |
| `dependabot-pr-review` | Review Dependabot PRs for security, compatibility and merge readiness | Optional |

### GitHub access for `dependabot-pr-review`

The skill can work without a token. In that case, it falls back to the `gh` CLI, which has no authentication inside the sandbox by default.

To give it authenticated read access:

1. Create a fine-grained personal access token.
2. Set the resource owner to the organisation that owns the repositories.
3. Limit access to the repositories you want to review.
4. Grant these permissions:
   - `pull_requests: read`
   - `checks: read`
   - `issues: read`
   - `contents: read`
5. Store the token as a secret scoped to this sandbox:

   ```bash
   sbx secret set di-kiro github
   sbx secret ls
   ```

The `sbx` proxy attaches the token to requests sent to `api.github.com`.

**Do not grant `contents: write` if you want to prevent the assistant from pushing code.**

The skill also supports optional `pull_requests: write` and `issues: write` permissions. These allow actions such as commenting on pull requests and, where the necessary permissions are available, merging them.

Only grant write permissions if you deliberately want the assistant to perform those actions with your approval.

Merging a pull request changes the remote repository, so treat it as a publishing action rather than a routine review task.

## Personal configuration

The kit supports shared and personal Kiro configuration.

Shared configuration lives in:

```text
kiro-kit/files/home/kiro-kit/shared/.kiro/
```

This is copied into `~/.kiro/` when the sandbox starts.

You can also maintain personal configuration in:

```text
kiro-kit/files/home/kiro-kit/personal/.kiro/
```

If this directory exists, its contents are copied over the shared configuration. The `personal/` directory is excluded from Git, so it is not included when the kit is published to the registry.

Personal configuration therefore only applies when you run the kit from a local checkout using `--kit kiro-kit`.

Keep credentials out of personal configuration. Use `sbx secret` instead.

## Troubleshooting

### Kiro keeps asking me to sign in

Check your authentication state inside the sandbox:

```bash
kiro-cli whoami
```

If you are not signed in, complete the device login flow again.

For missing skills, blocked network requests and other sandbox issues, see [Using a sandbox with your own repository](../../docs/user-guide.md).
