# syntax=docker/dockerfile:1
# Content recipe for spec.yaml (the docker/sandbox-kit:3 companion-pair form:
# same stem, found by convention).
#
# Ships the kit's config files into the overlay. They go under /opt/claude-kit
# rather than /home/agent so the overlay never carries a /home/agent directory
# entry that could change the ownership of the agent's home.
#
# The gitignored personal/ directory is included when it exists, so it only
# reaches sandboxes built from a local checkout (`--kit ./claude-kit`), never
# the image CI publishes.
FROM scratch
COPY files/home/claude-kit/ /opt/claude-kit/
