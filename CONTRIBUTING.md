# Contributing

1. Read `AGENTS.md` and the relevant design/requirements document before making a change.
2. Work on a feature or fix branch, not directly on `main`.
3. For behaviour changes, write a failing test first, verify the expected failure, implement the smallest change, then rerun the relevant and full test suites.
4. Keep a change scoped to one workflow or technical concern.
5. Update docs and acceptance tests when behaviour changes.
6. Do not change approved workflows, database engine, client platform, permission rules or deployment model silently.
7. Open a pull request with scope, design impact, tests run, security/data-integrity impact and remaining risks.
8. Never include secrets or real operational data in commits, screenshots, logs or test fixtures.
