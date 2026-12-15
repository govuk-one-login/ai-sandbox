# syntax=docker/dockerfile:1
# Content recipe for spec.yaml (the docker/sandbox-kit:3 companion-pair form:
# same stem, found by convention).
#
# Shared agent skills are resolved here, when the kit is built, rather than
# inside the sandbox: Docker's built-in claude image has no Node, and sbx
# mounts the host's shared skills store read-only over ~/.claude/skills. The
# skills are bundled under /opt/claude-kit/skills and exposed in
# ~/.claude/skills by the agent-skill@1 entries in spec.yaml.

# Agent Manager needs Node and git. The CLI version is pinned: bump it
# deliberately after checking the release.
FROM node:22.23.5-bookworm AS skills
COPY files/home/claude-kit/shared/ai-skills.yml /tmp/ai-skills.yml
# Agent Manager installs each skill as a symlink into its git cache, named
# <host>~<owner>~<repo>~<skill>. Copy with -L to bundle the real files, under
# the plain skill name that spec.yaml's agent-skill@1 entries point at.
RUN HOME=/build npx -y @ai-agent-manager/cli@1.23.1 govuk-one-login/agent-skills \
      --config /tmp/ai-skills.yml \
 && mkdir -p /out \
 && for d in /build/.claude/skills/*; do cp -rL "$d" "/out/${d##*~}"; done \
 && ls /out

# Files go under /opt/claude-kit rather than /home/agent so the overlay never
# carries a /home/agent directory entry that could change the ownership of
# the agent's home.
#
# The gitignored personal/ directory is included when it exists, so it only
# reaches sandboxes built from a local checkout (`--kit ./claude-kit`), never
# the image CI publishes.
FROM scratch
COPY files/home/claude-kit/ /opt/claude-kit/
COPY --from=skills /out/ /opt/claude-kit/skills/
