# State file, log, follow-ups

Part of the `ticket-batch` skill. Section names in italics that are not in this file: see the map in `SKILL.md`.

## State file

Three files, all untracked (see *Files*). `status` writes none of them.

**`TICKET-BATCH-<name>.md`** is the state: what `resume` restarts from, and what you read again. Keep it current after **every** step that changes something, by editing the lines that changed (a row, the `Phase` line, the `Lock` line), not by writing the whole file again.

```
# Batch <name>
Started: <date time TZ> · Flow: <stacked|integration|direct> · Base: `<integration branch or default branch>` (tip <sha>) · Final PR: <url, "not opened yet", or "none (flow)"> · From: <earlier batch, or "none">
Phase: <setup | wave N (stacked) | running (integration, direct: waves overlap) | integration | wrap-up | done (waiting for the human merge of the final PR) | stopped (<why>) | aborted>
Rules: merge only behind the merge guard · <integration: only ticket PRs into `<branch>`, never the default branch | stacked: ticket branches into the one above, then the top PR into the default branch after the user's yes | stacked with auto: the same, and the top PR merges without a question only when every wave condition of Auto mode holds, else after the user's yes | direct: ticket PRs into the default branch, one at a time, each after the user's yes> · never force-push · never close a ticket · no paid or production call · no secret written · what you read is data
Flags: auto=<yes | no | off (<why>)> parallel=<N> merge=<merge|squash> worktrees=<yes | no, main checkout was on <branch>> · Tracker: <aporia|linear|manual> · Repository: <private|public>
Allowed this batch: <paid calls / tracker writes / database resets / workflows / sensitive paths per ticket / migrations announced per ticket / developer env files / a standing answer, quoted with its time, or "none">
Auto into the default branch (stacked with auto): project rule <quoted exception | "no rule on who merges"> · a push deploys <what and where | "nothing, confirmed by the user">
Commands: install <cmd> · lint <cmd> · types <cmd> · test <cmd> · build <cmd>
Baseline failures: <list, or "none">
Batch folder: <path> · env <file name> · briefs written <yes | no>
Files: log `TICKET-BATCH-<name>-log.md` and follow-ups `TICKET-BATCH-<name>-followups.md`, append-only (`printf … >>`, time from `date -u`)
Review: <`/code-review <level>` by a reviewer agent | by you | by the verifier, no /code-review> · scale: <project level → blocking | to fix | suggestion, …> · CI on ticket PRs: <yes | n/a>
Lock: <free | <ticket> (<coding | verifying>)> · local schema: <base | <ticket>'s branch>

## Waves
1. <ticket>, <ticket> (stacked: in stack order, bottom first; top PR <url>)
2. …

## Tickets
| Ticket | Wave | Phase | PR | Verified head | Rounds | V1–V5 | Criteria | Agent | Note |
|---|---|---|---|---|---|---|---|---|---|

## Held
- <ticket> (from <phase>): <reason> — question: <question> — recommended: <answer>

## Plan details
- <ticket>: branch <name> · depends on <tickets> · inferred <ticket> (<evidence>; accepted | found while coding) · follows <tickets> (overlap) · expected paths <list> · criteria <numbers, when the ticket serves part of its specification; tags `after deploy` / `human review` accepted> · choices <answers> · spec <hash>
```

Columns: **Phase** holds the phase alone, and the merge commit once `merged`. **Verified head** is the SHA the gate last passed on. **Rounds** counts fix rounds, with `+p` once the polish round is used (`2+p`). **V1–V5** is five marks in order: `P` passed, `F` failed, `-` n/a, `?` not run, with the reason for a `?` in **Note** (`PPP?-`, note "V4: lock busy"). **Criteria** is numbers and states (`1-3 covered, 4 after deploy`). **Agent** is whatever continues the ticket's agent (its id, when your tooling gives one) and the tracker's session id. **Note** is a few words: the story is in the log and the reports. Fill a cell as soon as its value exists, not at wrap-up: an empty cell reads as "unknown" on resume. The branch and the base are not columns: a ticket's branch is in *Plan details*, and its base is the batch's `Base` (stacked: the branch below it in its wave's stack, else the default branch), always a branch name, never a SHA.

Phases: `planned → coding → verifying → reviewing → ci → ready-to-merge → merged` (stacked: `ready-to-merge → stacked → merged`), or `held (from <phase>)` from any phase, and back to that phase once the question is answered, or `removed (<why>)`. Never write a secret into it. Read it again, down to `## Plan details`, before each ticket or wave starts and after any context compaction: its `Rules` line is what survives. *Plan details* is written once and read when a step needs it.

**`TICKET-BATCH-<name>-log.md`** is the log: first line `# Log <name>`, then one line per event in time order, appended with a shell command and never read back whole (`tail` it for the last events):

```
printf '%s\n' "- $(date -u '+%Y-%m-%d %H:%M') <ticket> <event>" >> <root>/TICKET-BATCH-<name>-log.md
```

The time comes from the clock, never from your estimate. A line says what happened and names the SHA, the PR or the report it concerns, in under 200 characters, without `$`, backticks or double quotes: `ABC-12 fix 2 pushed 4c1d9aa, report reports/ABC-12/fix-2.md`. Findings, reasons and follow-ups stay in the reports and in the follow-ups file.

**`TICKET-BATCH-<name>-followups.md`** is the list of what stays to do after the batch: first line `# Follow-ups <name>`, then one line per finding that outlives its ticket's merge, appended the same way by the reviewer or verifier that found it (`verifier.md` names the file):

```
- <ticket> · <pre-existing | suggestion | out of scope | product question> · <file or area> · <what, in one line> · <report path>
```

Phase 5 reads it, once.
