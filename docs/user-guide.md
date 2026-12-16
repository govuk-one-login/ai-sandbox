# Using a sandbox with your own repository

Each kit in this repository lets you run an AI assistant in a Docker sandbox against directories you choose. The assistant can work on your files, but you remain responsible for reviewing and publishing any changes.

Each kit has its own setup, agents and permissions. See the relevant guide for details.

| Kit | Guide |
|---|---|
| `kiro-kit` | [Using the Kiro sandbox](../kiro-kit/docs/kiro-user-guide.md) |
| `junie-kit` | Not yet written |
| `opencode-kit` | Not yet written |

## What the sandbox is for

The sandbox lets the assistant work on your code while keeping important decisions in your hands.

The assistant should not:

- Push commits to a remote repository.
- Approve or merge pull requests, or release changes on your behalf.
- Access hosts outside the network allowlist.

Within these boundaries, the assistant can edit files in the directories you mount.

**You review the changes and decide what gets published.** Everything the assistant produces should be treated as a proposal until you have reviewed it.

## Keeping control of pushes

Push changes from your host using your own credentials, not from inside the sandbox.

To maintain this separation:

1. **Keep write-capable tokens out of the sandbox.** Do not store tokens with `contents: write` permission as sandbox secrets. A GitHub token without this permission cannot be used to push repository contents.
2. **Keep credentials out of Git configuration.** Do not embed tokens in remote URLs or store them in Git configuration inside mounted directories.
3. **Mount only what the assistant needs.** Mount your project rather than your home directory or other locations containing credentials.

### What stops a push

Two technical measures apply to every kit:

1. **No credentials by default.** No kit configures a Git credential, token or SSH key. Without a credential, the assistant cannot authenticate a push.
2. **SSH is closed.** Each kit's network allowlist permits HTTPS (port 443) to specific hosts and nothing on port 22, so SSH remotes such as `git@github.com:` do not work. HTTPS access to `github.com` exists so skills and dependencies can be downloaded. It is not a route for publishing code.

Both measures fail if you supply a write-capable credential. With a token that has `contents: write`, or credentials in a remote URL, the assistant can push over HTTPS.

Some kits also instruct the assistant not to push. A kit's guide says whether it does. An instruction to the model reduces the chance of a push and does not enforce anything.

## Creating a sandbox

The one-time setup and the `sbx create` and `sbx run` commands are in the [Using a kit](../README.md#using-a-kit) section of the repository README.

Each path after the kit reference is a directory on your host that the sandbox can see. Pass as many as you need, for example the repository you are changing and a second repository it depends on. The assistant cannot see any directory you do not list.

Directories are writable by default. The assistant works on those files directly, so there is no separate copy to synchronise. Add `:ro` to make a directory read-only, which suits reference material the assistant should read and not change:

```bash
sbx create <kit-reference> ~/work/my-service ~/work/shared-docs:ro --name <sandbox-name>
```

### Updating a kit

A sandbox retains the kit version it was created with.

To use a newer version, delete the existing sandbox and create it again.

You can also pin a specific kit version by replacing `:latest` with a version tag, such as `:1.0.0`.

## A typical session

1. **Start the sandbox:**

   ```bash
   sbx run --name <sandbox-name>
   ```

2. **Describe the task.** For changes involving several files, consider asking for a plan before implementation.

3. **Review the changes** on your host:

   ```bash
   git diff
   ```

4. **Review any local commits** the assistant created:

   ```bash
   git log -p
   ```

5. **Push from your host** once you are satisfied with the changes.

## Secrets

Use `sbx secret` to provide credentials when a kit needs access to an external service.

The `sbx` proxy attaches secrets to matching outbound requests without storing their actual values inside the sandbox.

The required secret depends on the kit and service. Check the kit's guide or README for details.

For example, to configure a GitHub token:

```bash
sbx secret set <sandbox-name> github
sbx secret ls
```

**Keep secrets scoped to individual sandboxes.** The `-g` option makes a secret available to every sandbox on your machine, so use it only when that broader access is necessary.

## Network access

Each kit defines which external hosts its sandbox can access. Requests to other hosts are blocked.

See the kit's guide for its network allowlist.

To investigate blocked requests, run:

```bash
sbx policy log
```

## Skills

Each kit installs a set of skills when the sandbox starts.

Skills provide reusable instructions for specific tasks, such as reviewing a Dependabot pull request or creating small, reviewable commits.

Some skills need credentials to access external services.

The kit's guide lists the available skills, what they do and any access they require.

## Troubleshooting

### A skill is missing

Check the sandbox logs and status:

```bash
sbx logs
sbx status
```

A skill that failed to install is usually a blocked host. Check `sbx policy log`.

### A network request fails

Run `sbx policy log` and check whether the destination host was blocked by the kit's network policy.