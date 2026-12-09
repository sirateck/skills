# Verification and local stack

Part of the `ticket-batch` skill. Section names in italics that are not in this file: see the map in `SKILL.md`.

## Verification

The gate every ticket passes before its merge. Each level is recorded in the state file and in the PR body as `passed`, `failed`, `n/a` or `not run (why)`, with the head SHA it was checked on (the state file's table shortens these words, see *State file*). A new head voids V1–V2 always, and V3–V5 for the files it touches.

| Level | Check | Passes when |
|---|---|---|
| V1 Static | lint, type-check, build | zero errors (warnings allowed if the project allows them) |
| V2 Tests | full suite; new tests the criteria or project rules require | suite green apart from the baseline, required tests exist and pass |
| V3 Criteria | every acceptance criterion of the ticket | each `before merge` criterion is `covered` with its proof (the `after deploy` and `human review` ones accepted in the plan stay `notVerified` with their tag), or the ticket is not auto-mergeable |
| V4 Behavior | run it locally and exercise the scenario the criteria describe | the scenario behaves as specified; proof recorded (screenshot, response, log) |
| V5 Data | apply the migration on the local stack, regenerate whatever the project derives from the schema (types, client), if anything | applies cleanly, no drift in generated files, reversible or documented as not |

**Applicability is mechanical.** V4 applies when the diff touches a UI, route, API or CLI entry point, or a criterion describes observable behavior. V5 applies when the diff touches migrations or schema. Otherwise the level is `n/a`, as is a part of V1 whose command the project does not have (decided once in the plan, not per ticket). `not run` is never a pass.

**Criterion states** (same words as Aporia): `covered` (verified to hold: name the test or the manual run), `notCovered` (verified not to hold: back to fixing), `notVerified` (not checked: say why). Never mark `covered` without a proof you produced in this batch. `covered` is set by someone who did not write the code: they run the named test and read its assertions, or redo the manual run. There is no fourth word: a criterion met in part is `notCovered`, with what is missing.

**Proofs** stay in the batch folder, outside the repository, apart from the files for a human to read (see *Files*). A PR body or tracker report gets one line per proof: the command, the status, the assertion that held. Never raw headers, cookies, env values or log dumps. On a public repository, PR titles and bodies name tickets by id and a one-line summary, never pasted tracker text.

**Paid paths**: when exercising behavior would trigger a paid call, block or stub it (for example by intercepting the request locally) and mark that criterion `notVerified` unless the user allowed the call.

**A real key for an allowed paid call** comes from the env file the user named, loaded by the project's own env loader or the runtime's (`--env-file`, dotenv), never parsed by hand: quotes, `export` and trailing comments break a hand-made parser. Pass it to the one process that needs it, never into the batch env file, a worktree, a log or a proof. Before the paid run, check the key on a free call of the same service (listing models, an account endpoint). When that check fails, first look for a mistake in how you loaded the key (wrong file, wrong variable, quotes or a comment kept in the value), and only then ask the user about the key itself, with the HTTP status alone.

## Local stack

- **Env**: worktrees never get the developer's env file. Build one batch env file from the project's example file, with the local stack's values and dummy values for paid and production keys. A level that cannot run with it is `not run (needs real credentials)`.
- **Env with `--no-worktree`**: the work runs in the main checkout, next to the developer's env files, which most frameworks load on their own. The plan says which of the two holds: the project has a way to point every test and run command at the batch env file, and the batch uses it; or the user accepts, in the plan question, that the batch runs on their env files. In the second case the keys are real: the local-target check below runs before the first test, and every path that could spend or reach production is stubbed or `notVerified`, as in *Paid paths*. With neither, V2, V4 and V5 are `not run (developer env)`.
- **Local means local**: before any migration or reset, and with `--no-worktree` before the first test or local run, print the target (the host or the file path alone, never the URL or a credential). A loopback host, a local socket, a local database file, or the service name the project's own local container setup gives its database are local. Anything else stops the batch.
- **One schema at a time**: the local database holds the schema of the last branch that migrated it. When a migration ticket runs, it merges before the tickets running alongside it (in the stacked flow, the other tickets of its wave; it sits lowest in the stack it can), and those tickets run their database-backed checks (tests that need the database, V4, V5) only once they are up to date with it (step 1 of 3.4). If the migration ticket ends `held`, reset the local database to the schema of the ticket's base before those checks, and count that possible reset in the plan.
- **One lock, for the schema**: starting, migrating and resetting the local stack belong to one actor at a time, named on the state file's `Lock` line. The agent of a ticket with a migration holds the lock while it codes (at most one at a time, since migrations are a hot spot); other agents never start, migrate or reset anything. V5 needs the lock, and so does V4 on a branch that carries a migration.
- **Shared use**: while nobody holds the lock and the local database is at the base's schema, several verifiers may run V4 at the same time, each on the dev-server port you gave it (one per ticket) and on fixture rows of its own, named after its ticket and deleted when it ends. A V4 that needs a reset, a schema change or a service that exists only once waits for the lock. Waiting is not a reason to put V4 off until Phase 4: a level put off is `not run`, and a ticket merged that way is the first suspect of every later failure.
- **Resets** of the local database happen only as many times as the plan announced and the user accepted.
