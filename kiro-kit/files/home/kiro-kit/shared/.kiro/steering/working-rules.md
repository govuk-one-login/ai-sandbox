# Working rules

Always-on rules for every task. Keep this file short: it is loaded into every session.

## Scope

- Do one task at a time. If a request bundles several, say so and do them as separate pieces.
- Use the smallest design that satisfies the request. Reuse existing abstractions and project patterns before adding new ones.
- Only change files the task needs. Mention anything unrelated you noticed instead of fixing it.
- Read the specific files, folders or docs you are pointed at. Avoid scanning the whole repo or dumping large outputs.

## Validation

- Prove behaviour, don't just claim it: run the project's build, tests and lint for touched code, and report the commands and results.
- If you cannot run a check, say so and say why.

## Review hygiene

- Call out dependency, lockfile and generated-file changes explicitly.
- Use no real personal data in code, tests or fixtures.
- Keep risks and open questions explicit. Treat all changes as developer-authored: the developer reviews the diff.

## Report

When finishing a task, state: scope, main design choice, behaviour changed, validation evidence.
