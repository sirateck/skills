# Phase 3: run the tickets

Part of the `ticket-batch` skill. Section names in italics that are not in this file: see the map in `SKILL.md`.

## Phase 3: Run the waves

**When a ticket starts.** Stacked flow: wave by wave, since a wave ships as one stack. A wave starts only once every ticket of the wave before it is `merged` or `held`. Integration and direct flows: no barrier between waves. A ticket starts as soon as every ticket it follows, through a dependency or an overlap edge, is merged into its base, and an agent slot is free (`--parallel`). A ticket of wave 2 may thus start while a ticket of wave 1 that it does not follow is still running. Free slots go to the startable tickets in plan order: wave, then priority, then id. The plan's waves only show that order. A ticket that follows a `held` one does not start (see *Held tickets*).

Each started ticket goes through the steps below; with the stacked flow, each wave goes through 3.5 once all its tickets are ready or held.

### 3.1 Start the ticket agents

- At most `--parallel` agents at once. First `git fetch origin`. Integration flow: check that the integration tip is the one you recorded. Stacked and direct flows: take the current tip of `origin/<default>` (others may push to it) and record it. When a ticket or a wave may start is said at the top of Phase 3. Each ticket gets a fresh worktree on a new branch at that tip: `git worktree add --no-track -b <branch> <path> <sha>` (a ticket carried over with its branch keeps it, see *Carry-over*). `--no-track` matters: a branch that tracks its base ends up pushed to it. Create the worktrees yourself, one after the other, before their agents start: concurrent git commands in one repository fight over locks.
- Each agent gets its ticket's prompt, which points it at `brief.md` (see *Agent briefs*). With `--parallel 1` or no subagent support, run the brief yourself, one ticket at a time.
- Install dependencies in each worktree with the project's install command. Prefer a shared cache when the package manager offers one, and send the install's output to a file.
- Set the ticket to `coding` in the state file.
- **An overlap that does not happen**: expected files are an estimate. Once the earlier ticket of an overlap edge has pushed its branch, compare its real diff with the files the edge was about. When it touches none of them, and no hot spot the two tickets share, release the edge: the later ticket no longer waits for the earlier one (stacked: it may start before its wave) once its dependencies allow, and the log says why. Dependency edges, accepted inferred ones included, are never released this way. If a later push of the earlier ticket touches those files after all, the later ticket keeps going and is brought up to date before its own merge, as in step 1 of 3.4 (stacked: it sits above the earlier one in the stack).

### 3.2 Collect each agent's report

An agent ends by writing its report file and answering in a few lines (see *Context budget*), with one of: `ready` (branch pushed, PR open against the ticket's base, its own checks green), `held` (with the reason and the question for the human) or, only when its prompt asked for a plan check, `plan` after step 2: check the plan against the ticket's criteria, then continue the agent or mark the ticket `held`. Check a `ready` claim against live state: the branch is on the remote, the PR is open against the ticket's base and, with a tracker that links PRs, the ticket shows it (see *Link check*). Any other ending, or a claim that does not hold, is `held (agent failed)`. A `held` ticket stays out of the rest of the wave; the others go on.

- **A stop that is not the ticket's end.** An agent that stops on a transient error (usage limit, quota, network, a model that is unavailable) did not end its ticket: restart it once in the same worktree, with "resuming: read `git status` and `git log` first", and log the restart. A second such stop on that ticket makes it `held (agent failed)`. A verifier or reviewer agent that stops this way is restarted the same way.
- **A stop that hits every agent at once** (a usage limit that pauses the whole session, a restart of the session or of the machine) counts against no ticket. Log it once. When work can go on, first bring the local stack back: a restarted machine has stopped its services, and the local-target check of *Local stack* runs again before any database-backed step. Then read the state file and each running ticket's last report file, and restart each agent where its report or its worktree shows it stopped. Never rebuild an agent's result from memory: a step without a report file is run again.

### 3.3 Verify, review, fix (per ready ticket)

Run the gate in *Verification* on the ticket's head, then the review. Both are done by someone who did not write the code, and each ends in a report file.

- **Spec check**: the verifier first reads the ticket again and compares it with `specs/<ticket>.md`. A change of substance in the spec or the criteria (one added, removed or reworded, a decision changed) ends the verification with `spec changed` and what changed: the ticket is `held`. Formatting, labels, comments and the ticket's stage are not a change.
- **A head under check is frozen.** From the moment a verifier or a reviewer starts on a ticket until every one of them has reported, nothing changes in that worktree or on that branch: no edit, no commit, no update from the base, no push, by the ticket's agent or by you. Send a fix round only once all the reports on that head are in, as one round. When the head has to move before that (a spec change, an answer from the user), stop the agents that check it first; what they had not finished is run again on the new head. A check whose head moved under it proves nothing and is run again.
- **Verification**: with subagent support, V3–V5 go to one verifier agent per ticket (see *Agent briefs*). It gets the criteria and the diff but not the author's table, writes its report to `reports/<ticket>/verify-<n>.md`, and answers with the verification table alone, one line per level. Without subagents, you do the verification.
- **Review**: Claude Code's `/code-review` on the ticket's PR: `/code-review <level> <pr>`, at the level the project's rules ask for, else `high`; `max` and `ultra` only when the project's rules or the user ask for them. Never pass `--fix` (fixes go to the ticket's agent) and pass `--comment` only when the project's rules allow agent comments on PRs. `/code-review` reads the project's `CLAUDE.md` rules itself; name in its target or prompt any other blocking rule the project sets. Where `/code-review` is not available (another agent tool), the verifier reviews the diff instead, for correctness, security, data and the project's blocking rules, and says so in the verification table.
- **Where the review runs**: where its text stays out of your context. Give it to a reviewer agent that runs `/code-review`, writes every finding to `reports/<ticket>/review-<n>.md` (severity, file:line, what is wrong and why) and answers with the count per severity and one line per blocking finding. Try this on the batch's first PR. When your tooling does not let a subagent run `/code-review` at the level asked (it cannot start reviewers of its own), run it yourself for the rest of the batch, write its findings to the same file at once, and record on the state file's `Review` line which of the two holds.
- **Severities**: `/code-review`'s `important` is **blocking**; `pre_existing` is not this ticket's to fix and goes to the follow-ups; `nit` is a **suggestion**. When the project's rules set their own scale, the plan maps each of its levels to one of three: **blocking** (the level the project itself calls blocking), **to fix** (a middle level, when the scale has one: a defect worth fixing before the merge that the project does not call blocking) and **suggestion**. The mapping is fixed for the batch. A finding keeps the level its reviewer gave it: you never lower one yourself. A finding you think is wrong goes back to the reviewer with your reason; only the reviewer withdraws it, or the user dismisses it.
- **V1–V2 run once per head SHA.** When CI runs on this PR (Phase 0 step 8), its green run on the head SHA is the evidence for the V1–V2 commands it runs: run locally only the ones it does not. Without CI on this PR, the verifier runs V1–V2 once on that head.
- **Who fixes**: gate failures and every blocking finding go back to the ticket's agent: continue it, or start one in the same worktree with its ticket's prompt, and give it the path of the report, not its content. *To fix* findings ride along in the same round.
- A **fix round** is one push made in answer to a gate failure or a blocking finding. After it, V1–V2 run again on the new head, the verifier checks again the levels whose files the fix touched, and the review reads the delta only: the reviewer (the same agent, continued, when your tooling can) takes `git diff <last reviewed head>..<new head>` and the report the round answered, and says, finding by finding, fixed or not, and whether the delta itself adds a blocking defect. The full `/code-review` is not run again: a second full pass over lines the first one cleared brings new opinions, not new defects, and one more round each time. Only a gate failure, a blocking finding left unfixed or a blocking defect in the delta opens a new round. **At most 3 fix rounds** per ticket, then mark it `held`, with what still fails; its question offers one more round limited to that finding, a merge as it is with a follow-up, or leaving the ticket out of the batch.
- A **polish round** takes what is worth fixing before the merge and does not block: the *to fix* findings left once nothing blocks, and the suggestions that are cheap and sit on the ticket's own lines. At most one per ticket. It is not a fix round and needs no question; it is checked like one (V1–V2, then the delta). A blocking defect in its delta opens a fix round; anything else it leaves goes to the follow-ups. You never read the delta yourself to wave a round through.
- **Nothing found is lost**: every suggestion, `pre_existing` finding or out-of-scope finding that stays gets one line in the follow-ups file (see *State file*) and one unchecked item in the PR body. Suggestions do not block.
- **CI**: when Phase 0 step 8 found no workflow for this base and the batch's first PR got no check within two minutes, CI is `n/a` for the whole batch: do not wait again. Otherwise wait up to two minutes for a check to appear on the head SHA, then run `gh pr checks <pr> --watch --fail-fast` in the background. Red CI opens a fix round. No check at all is `n/a`: never green, never a fix round; the local gate and the final PR's run after each merge are then the evidence. One re-run without a code change is allowed and is not a round. CI that cannot start: `held: CI unavailable`. A cause that is not the ticket's (the runners' billing or quota, an outage of the host) holds no ticket: pause every merge, tell the user once, and go on when CI runs again, or under a *CI waiver* when the user gives one. A failed run is read by the ticket's agent, not by you: give it the run id and `gh run view <run> --log-failed | tail -n 150`. A red check that is not a GitHub Actions run has no such log: hand over its name, description and link from `gh pr checks <pr> --json name,state,description,link`.

### 3.4 Integration flow: merge into the integration branch, one at a time

Merge tickets as they become ready; plan order only breaks ties, except that a migration ticket merges before the tickets running alongside it (see *Local stack*). For the next ticket to merge:

1. **Bring it up to date.** `git fetch origin`. If `origin/<integration>` (in the direct flow, `origin/<default>`) is not an ancestor of the ticket's head (`git merge-base --is-ancestor`), merge it into the ticket branch in its worktree and push normally. A trivial conflict (imports, barrel files, migration timestamps, a lockfile or generated file regenerated by its tool and never hand-merged) may be resolved; on any other, run `git merge --abort` and give the merge to the ticket's agent, which knows its own side of those lines: it merges the base in its worktree, keeps what both tickets do, and pushes. That is not a fix round. When it cannot keep both without changing what either ticket does, the ticket is `held` with the conflicting files. When the merge changed a dependency manifest or a lockfile, install again in the worktree. After an update, V1–V2 again on the new head (by CI when it covers the PR), and V3–V5 only when a ticket merged since touched the same files or a shared hot spot. The review carries over to the new head when the merge was clean. When a conflict was resolved, nobody has reviewed those lines: the ticket's reviewer reads the resolution alone (`git show --remerge-diff HEAD`) before the merge, in `--auto` too, and a blocking finding there is a fix round.
2. Without `--auto`: show the ticket's verification table and remaining suggestions, and ask to merge; a no makes the ticket `held` with the user's reason. With `--auto`: merge only if the ticket is auto-mergeable (*Auto mode*); otherwise ask, naming the condition that failed. A level that was not run, or that was put off until Phase 4, is not a pass.
3. Merge behind the *Merge guard*.
4. After the **first** merge of the batch, open the final PR and run the check in *Tracker automation*. After every merge, update the final PR's title (see *Final PR*). When PR-level CI is `n/a`, wait for the final PR's run on the new tip (when it has one) before the next merge; a red run is handled like a Phase 4 failure.
5. Two migrations running at the same time (an unpredicted one; migrations are a hot spot): after the update, check that their timestamps still apply in dependency order, and re-run the migration step of the gate.
6. Remove the merged ticket's worktree once `git status --porcelain` is empty there; otherwise it stays and its content is noted in the state file. Keep the remote branch (GitHub may delete it on merge; do not delete it yourself).
7. Update the ticket's row in the state file, check it as *State file* says, and append the log line.

A ticket that depends on a `held` ticket becomes `held` too, with "waits for <ticket>". Stacked flow: a wave ends when every ticket of it is `merged` or `held`.

### 3.5 Stacked flow: assemble the wave, then merge its top

Read `references/stacked.md` before the first wave is assembled; it holds the six steps that other sections cite as "step N of 3.5". In short: once every ticket of the wave is `ready-to-merge` or `held`, order the ready ones into one stack, merge each branch into the one above it, verify the top, retarget every PR to the default branch, wait until every check of every PR is green at the same moment, then merge the top PR after the user's yes or under *Auto mode*.

### 3.6 Direct flow: merge into the default branch, one at a time

As 3.4, with these differences:

- Ticket PRs open against the default branch, and step 1 brings a ticket up to date with `origin/<default>`. Others may push to the default branch: a moved tip is not an alarm, only a reason to update.
- Step 2 always asks, `--auto` or not (the flag is refused with this flow, and has no effect in a batch that switches to it): show the ticket's verification table, its remaining suggestions, its checks and what the push to the default branch deploys, and ask for a yes to merge it.
- Step 4 has no final PR: once the ticket is merged, wait for the default branch's CI run on the new tip. A red run stops the batch: report it, never merge on top of it. A run that could not start is covered by a *CI waiver* only.
- A ticket that depends on another starts only once that one is merged into the default branch.

### Merge guard

Before every merge, all of these hold; any mismatch makes the ticket `held`:

- Integration flow: after `git fetch origin`, the integration tip is the one you recorded at setup or after your last merge. A tip this batch did not produce stops the batch: someone pushed to the branch. One case only goes on: the new tip is a merge commit whose first parent is the recorded tip and whose second parent is on `origin/<default>` (a human pressed "Update branch" on the final PR). Tell the user, record the new tip, and bring the next tickets up to date as step 1 of 3.4 says. The final PR, once opened, is still open; when it is merged or closed, see *Final PR merged early*.
- `gh pr view <pr> --json state,isDraft,baseRefName,headRefName,headRefOid,mergeStateStatus`: the PR is open and not a draft, the base is the branch it merges into (the integration branch, or the default branch for the direct flow and for the top of a stack), the head is the ticket's recorded branch, the tip of that base is an ancestor of the head SHA, and that SHA is the ticket's verified head: the gate and CI passed on it (under a *CI waiver*, the local CI run stands in for CI), and the review passed on it or was carried over to it by step 1 of 3.4. For a merge into the default branch, also: `mergeStateStatus` is `CLEAN` (under a *CI waiver*, `UNSTABLE` is accepted when the only checks that are not green are the ones the waiver covers), and either the user's yes was given for this PR at this head, or (top of a stack, `--auto`) every wave condition of *Auto mode* was checked and held, the three conditions before the batch included, on this head and on the head of every PR below it.
- Merge with `gh pr merge <pr> --merge --match-head-commit <sha> --subject "<project commit style, naming the ticket and the PR number>"` (with `--merge-method squash`, outside the stacked flow: `--squash` in place of `--merge`; for the top of a stack, the subject names the wave and the tickets of the stack). Then confirm the PR is `MERGED`, fetch, and record the new tip. A merge call that fails or times out may still have merged: read the PR's state before any retry.

### CI waiver

When CI cannot start for a cause that is not the ticket's (the runners' billing or quota, an outage of the host), merges wait. The user may prefer to go on: offer it once, when you tell them, with waiting as the recommended option. Only the user's words give a waiver, never a project rule or your own judgment.

- **Record it** before the first merge it serves: their words and the time, under *Allowed this batch* and in `## Decisions`.
- **It covers checks that never started**, and nothing else. A job that the host refused shows as failed with no step run: read the job before you call it "not started". A check that ran and failed, or that is still running, blocks as always, and so does a red check of another service.
- **Local CI replaces it.** A verifier agent runs every step of the workflows that would have run on this PR, in a fresh clone at the exact head SHA, without a cache, through `guarded.sh`, and writes `reports/<ticket>/local-ci-<n>.md`. A failing step is red CI. A step that cannot run locally is named in the merge question. A new head needs a new run.
- **Every merge under it asks**, in `--auto` too, and the question says that CI did not run, what the local run covered and what it did not, and, for a merge into the default branch, that its own runs and its deployment may not start either.
- **No bypass.** When GitHub refuses the merge because a required check is missing (`BLOCKED`), leave the PR ready and hand it to the user: never `--admin`, never a change to the branch's protection.
- **It ends when CI starts again.** The next merges need real CI. Rerun the workflows on the current tip of the base first: a red run there is handled like a Phase 4 failure. Until they are green, what was merged under the waiver is listed as "merged without CI".
- A merge of one ticket branch into another during assembly (3.5) is not a PR merge: its guard is that both branches are this batch's, at their recorded heads, and that nobody else pushed to them.

### Final PR

Integration flow only: the pull request from the integration branch to the default branch, which a human merges and you never do. The stacked and direct flows have none. Read `references/final-pr.md` right after the **first** merge of the batch: it says how to open the final PR (as a draft, kept a draft until Phase 5), what its body says meanwhile, and how its title follows the merges (merged tickets only, rewritten after every merge and every revert).

Read the final PR's state (`gh pr view <final> --json state`) before each ticket starts, on each agent report, and in the *Merge guard*. Once it is `MERGED` or `CLOSED` while tickets remain: merge nothing, start no agent, and follow *Final PR merged early* in the same file.

### Held tickets

Record `held (from <phase>)` with the reason and the question. Held questions are queued: ask them when no ticket is waiting for its merge (stacked: when the wave has nothing left to merge), so a question never stops running agents. Each question states your recommendation as its first option. Once answered:

- The ticket is released, and with it every ticket held only for "waits for" it, directly or through another released ticket. Released tickets start as any other once the tickets they follow are merged (stacked: after the planned waves, in new waves computed as in Phase 1): a ticket never starts before the ticket it depends on is merged.
- A ticket without commits starts fresh on the current tip of its base. A ticket with commits goes back to the phase it left; step 1 of 3.4 (or, stacked, the next assembly) brings it up to date before its merge.
- A ticket reverted in Phase 4 never goes back to its old branch: once its base holds the revert, merging the base into that branch would undo the ticket there. It restarts on a new branch cut from the tip of its base, `<ticket branch>-redo<n>`, whose first commit reverts the revert (`git revert <revert commit>`), and goes through 3.3 and the merge step of its flow again.
- When the answer changed the ticket in the tracker, read it again, rewrite its spec file and record its new spec hash, so 3.3 does not hold it for the change the human just made.
- Its fix-round count is kept. A ticket held for reaching the limit gets one more round, to apply the human's answer, and none after that without a new yes.
- A ticket held because it needs what another ticket of the batch creates (see *Agent briefs*) is a dependency the plan missed. Once the user confirms it, record it in *Plan details* as `found while coding`, with its evidence: the ticket waits for that one, and is brought up to date with its base once that one is merged, before its agent goes on. A user who answers that the ticket does not need it releases it as it is.

**A standing answer.** A user may answer several questions at once ("from now on, follow your recommendation"). Record their words under *Allowed this batch*, with the time. It covers the held questions for which you stated a recommendation. It gives a ticket at most one round beyond the fix-round limit. Words that also let you merge without asking, in any flow, are a request for auto mode: handle that part as *Auto mode* says for a user who asks in words, record it in `Flags` rather than here, and apply its conditions, not the ones the words imply. Outside auto mode, a standing answer never covers a merge into the default branch, a revert, a paid or production call, a tracker write the plan did not list, or a question you have no recommendation for: those are asked. Each answer given under it is logged as such and listed in the final message, so the user can read back what was decided in their name.

### Tickets added or removed while the batch runs

Only the user adds or removes a ticket, in words.

- **Added**, including a ticket split off a batch ticket or created as a follow-up and taken into the batch: the ticket goes through Phase 1 on its own (read, refusal rules, criteria tags, open choices, dependencies and overlaps against the tickets not merged yet). Show a plan of a few lines and ask. Once accepted it gets its own row in *Tickets*, its line in *Plan details* and its place in *Waves*, before it starts like any other (stacked: in a new wave). A ticket split into others gets the phase `split into <tickets>`, and the progress of its parts goes in their own rows, never in its Note. In the integration flow after Phase 5, the final PR goes back to a draft until that ticket is merged or held, then its title and body are updated.
- **Removed**: the ticket's phase becomes `removed (<why>)`. Stop its agent, close its open PR, remove its worktree when it is clean (otherwise it stays and is listed), and delete its branch only if it was never pushed. Its overlap edges are released; the tickets that depend on it are `held` ("waits for"). The tracker stays as it is unless the user asks for a note there.

## Scope drift

Stop the ticket (`held`) and ask when its diff touches areas its spec does not mention, or when meeting a criterion needs behavior the spec contradicts or does not cover. Propose either narrowing the change or updating the ticket; the project's rules may require the ticket update before work goes on. Work discovered outside the ticket becomes a new ticket proposal, never part of this batch.

## Agent briefs

What every agent of the batch needs is written once. In Phase 2, fill the two templates of `references/briefs.md` with what is the same for every ticket (batch name, repository visibility, project rules, commands, baseline, env file, the never list, the report format) and write them into the batch folder: `brief.md` for ticket agents, `verifier.md` for verifier and reviewer agents. A change that concerns every agent (a command, the baseline, an env value) is made in those files, then told to the running agents in one line.

Each agent then gets a prompt that carries only its ticket's lines. Ticket agent:

```
You implement ONE ticket of the batch "<name>": <ticket id> — <title>.
First read <batch folder>/brief.md: it is the rest of this brief and binds you like this message.
Worktree: <path>. Branch: <branch>, starting at <sha>, the tip of <base branch>.
Spec: <"read it with <tracker tool>" | <batch folder>/specs/<ticket>.md>. Criteria you serve: <numbers>. Choices settled by the user: <answers, from *Plan details* and `## Decisions`, or "none">. Paid calls: <"none" | <service>, at most <share>, for criterion <n>, host <host>>.
Expected files: <list>. Hot spots shared with running tickets: <list>.
Tickets of this batch not in your base yet: <id — one line each, in your own words: what it creates or changes>.
Local stack: <"you hold the lock" | "do not start, migrate or reset anything">. Dev-server port, if you need one: <port>.
Tracker start: <step 1, see Trackers>. Tracker report: <step 6, see Trackers>. Plan check: <yes | no>.
Report file: <batch folder>/reports/<ticket>/code-1.md. Scratch folder: <batch folder>/scratch/<ticket>/.
```

Verifier agent (a reviewer agent gets the same lines, with `Levels that apply: none`):

```
You verify ONE ticket of the batch "<name>": <ticket id> — <title>. You did not write this code and you do not change it.
First read <batch folder>/verifier.md: it is the rest of this brief and binds you like this message.
Worktree: <path>, at <sha>. Pull request: <url>.
Spec as planned: <batch folder>/specs/<ticket>.md. Live ticket: <read-only tracker call>. Criteria to verify: <numbers>.
Levels that apply: <V3 | V4 | V5 | none>. Run now: <the V1–V2 commands CI does not cover | "local CI: every step of <workflow files>, in a fresh clone" | "none">. Paid calls: <"none" | <service>, at most <share>, for criterion <n>, host <host>>.
Local stack: <"you hold the lock" | "shared: your own fixture rows; start, migrate and reset nothing">. Dev-server port: <port>.
Review: <"none" | "run /code-review <level> <pr>" | "the delta <sha>..<sha>, against <report path>" | "review the diff yourself, with these blocking rules: <list>">.
Report file: <batch folder>/reports/<ticket>/<verify | review>-<n>.md. Scratch folder: <batch folder>/scratch/<ticket>/.
```

A fix or polish round is three lines to the ticket's agent: the round, the path of the report it answers, the path of its own report (`fix-<n>.md`).
