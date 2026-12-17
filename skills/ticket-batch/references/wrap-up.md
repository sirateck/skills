# Phases 4 and 5: integration verification, wrap-up

Part of the `ticket-batch` skill. Section names in italics that are not in this file: see the map in `SKILL.md`.

## Phase 4: Integration verification

No ticket merged: there is nothing to integrate and no final PR. Skip to the final message of Phase 5, with the `held` tickets and the offer of `/ticket-batch abort <name>`.

Stacked flow: each stack was verified as a whole before its merge (step 3 of 3.5); here, only check that the default branch's CI run on its final tip is green, then go to Phase 5. A red run is a failure as below.

Integration and direct flows: on the integration branch (or the default branch) once every ticket is `merged` or `held`, in a fresh worktree when a level has to run locally (`git worktree add --detach <path> origin/<base>`), or in the main checkout with `--no-worktree`:

- the static and test levels of the gate over the whole repository: the green CI run on the final tip (the final PR's, or the default branch's) is the evidence for the commands it runs; run locally only the ones it does not, or all of them when there is no CI;
- the behavior level over the critical path of **every** merged ticket together (two tickets that pass alone can break together);
- migrations applied from scratch on a reset local database (after the *Local stack* checks), and generated files without drift;
- every level a merged ticket still has as `not run`.

With subagent support, all of this runs in one verifier agent, given `verifier.md`, the merged tickets with their spec files and the levels still to run. It writes `reports/integration-<n>.md` and answers with one line per level and per ticket.

A failure here: find the ticket that caused it and give the fix to an agent on a **new** branch cut from the current tip of the base (the default branch, in the stacked flow), named `<ticket branch>-fix<n>`. Never reuse a merged branch: it would carry the ticket's old review and PR, and after a squash merge its commits are not ancestors of the squash commit and would replay the whole ticket. The fix PR goes through 3.3 and then 3.4, or 3.6 (its merge into the default branch needs a yes, in the stacked flow too, `--auto` or not). When no single ticket can be named as the cause, stop and report: never revert on a guess. When the fix round fails, propose to revert that ticket through a PR to the branch it merged into (its merge commit with `git revert -m 1 <merge commit>`, or its squash commit; in the stacked flow, the merge commit of the stack holds every ticket of the wave, so revert the ticket's own commits instead), and ask first, in `--auto` too: a revert is not a ticket merge. Do not propose it when a merged ticket depends on that one or builds on its migration: stop and report instead. After a revert the ticket is `held`, its id leaves the final PR's title (integration flow), and its tracker report is corrected: the criteria it had `covered` go back to `notVerified` and the body says the change was reverted. At most 2 integration fix rounds, then stop and report.

## Phase 5: Wrap-up

1. **Final PR** (integration flow; the other flows go to step 2): check that its title names every merged ticket and no other, mark it ready for review (or drop its `[do not merge]` prefix), and write its body:
   - first, how to merge it, so the default branch keeps what the ticket merges kept: with `--merge-method merge`, a merge commit (a rebase merge drops the merge commits that name each ticket's PR and branch, and a squash drops the ticket commits too: either loses the trace the tracker follows); with `--merge-method squash`, a merge commit or a rebase merge, whichever the repository allows (a squash collapses the batch into one commit). Then the ticket PRs still open. With branch auto-delete, merging this PR retargets them to the default branch: close or finish them first;
   - one section per merged ticket: summary, link to its merged PR, its verification table;
   - held tickets with their reasons;
   - migrations and one-off scripts to run, per environment, in order;
   - new environment variables;
   - rollback notes (down migrations if they exist; otherwise say there are none);
   - follow-ups the project expects after a user-facing change (user guides, docs), as unchecked items.
   Do not merge it. Do not request reviewers unless the project's rules say whom. Leaving the draft state is an event the tracker may react to: read the merged tickets' stages afterwards (see *Tracker automation*).
2. **Tracker report**: see *Trackers* (Aporia: run `aporia-report`).
3. **Follow-ups**: read the follow-ups file, once, and group its lines by area. Offer in one question to turn them into tracker tickets, the user choosing which; nothing is created without that yes, nor where the project's rules forbid tracker writes. The list goes in the final message either way.
4. **Close the state file**: run the whole-file check of *State file*, then set `Phase`. Never send the final message over a state file that still shows a merged ticket as running.
5. **Final message** in the user's language: merged / held / removed / follow-ups, the paid calls made per service against their limit, what was merged under a CI waiver, the answers given under a standing answer, the final PR link (integration), or the merged PRs with, for the stacked flow, each wave's top PR and whether it merged after a yes or without a question (`--auto`), the migrations, one-off scripts, environment variables and rollback notes still to apply, the metrics (time per ticket, fix rounds, review findings by severity), and, when the batch folder is `(ephemeral)`, the path of the reports copied next to the state file (see *Files*).
6. Notify the user (push notification tool when available) at the end, when a ticket becomes `held`, and when a wave's stack is merged (stacked).
