# Trackers

Part of the `ticket-batch` skill. Section names in italics that are not in this file: see the map in `SKILL.md`.

## Trackers

Detect in this order: Aporia (the `aporia:*` tools are available), Linear (a Linear MCP server is connected and the ids match its team key), manual (the user pastes specs).

### Tracker automation

With the stacked and direct flows, every ticket reaches the default branch through its own PR, and the tracker moves it as it moves any shipped ticket. After each merge, read the stage of every ticket it shipped: one whose PR is merged but that stays in progress (a PR GitHub marked as merged under a stack does not always trigger the tracker) is listed for the human, never moved by you.

A tracker that links pull requests to tickets may also move a ticket when a PR that names it opens (for example to In Progress, or to In Review once the PR is ready for review), whatever its base. When the first ticket PR opens, read that ticket's stage and record what moved it.

With the integration flow, the tracker may advance a ticket when its PR merges, even into the integration branch, or when the final PR, which names it, opens. If pre-flight shows it would, the human first sets a no-action rule for the integration branch in the tracker, or accepts the move in words. The pre-flight answer is only what the human expects: after the **first** merge of the batch and the opening of the final PR, read that ticket's stage again. If it moved and nobody accepted that, stop the batch and tell the human, naming the event that moved it as far as the tracker's history shows; never move it back yourself. Once the human accepts the move, record it under *Allowed this batch* and go on. The final PR carries the id of every merged ticket in its title, and no other id (see *Final PR*), so each ticket is linked to the PR that really ships it and a `held` ticket is not. With the `merge` method or the stacked flow, the ticket's commits and branch name also reach the default branch, which lets the tracker follow each ticket there. Commit messages, PR titles and PR bodies name a ticket by its bare id, never after a closing keyword (`Fixes`, `Closes`, `Resolves` and their variants): those ask the tracker or GitHub to close it on merge.

**Link check**: the link between a PR and its ticket is what moves the ticket later, so prove it. Once a ticket's PR is open, read the ticket again (Aporia: `aporia:get_task { task, workOrder: false }` and its `pullRequests`; Linear: the issue's links) and look for that PR by its number: another linked PR proves nothing. Allow the tracker a minute to see it. Not linked: put the ticket id in the PR title (`gh pr edit <pr> --title …`) and check again. Still not linked: the ticket is `held`. Check the other way too: the PR is linked to its own ticket and to no other. A link to another ticket comes from an id in the branch name, the PR title or a commit subject: remove its cause where you can (retitle the PR) and report it in any case, since that ticket will move with this PR.

**Every PR event counts**, not only the first: a fix PR that opens (Phase 4), the final PR leaving its draft state (Phase 5), a PR retargeted. After each one, read the stages of the tickets that PR names. A ticket the automation moved backwards or sideways is listed for the human, with the event that moved it. You set its stage back only when the plan listed that tracker write ("restore a stage the automation moved") and the user accepted it there, and never to a done state.

### Aporia

Read `references/aporia.md` in Phase 0, as soon as Aporia is the tracker: it holds the planning calls, the criteria split, the start (`take_task`), the plan check, the report and the wrap-up. In short: the ticket agent follows the `aporia-work` skill for its ticket, and you post each ticket's report once, when it is merged or finally held.

### Linear

- Read with the issue tool (title, description, labels, relations, `gitBranchName`). Branch = `gitBranchName`, adapted to the project's prefix rule when it has one. Workspaces format that name differently (`<user>/<id>-<title>`, `<id>/<title>`, `<id>-<title>`): whatever you change, the issue id stays in the branch name, and it goes in the PR title too.
- Agent step 1: move the issue to the project's "in progress" state only if the project's rules allow agents to, and only when Linear's GitHub integration does not already do it when the PR opens (*Tracker automation* records which).
- Agent step 6: nothing. After the ticket's merge (into the integration branch, or into the default branch), you post a comment with the PR link and the verified criteria table, only if the project's rules allow agent comments.
- Never move an issue to a done state.

### Manual

Each ticket = the pasted text. Branch = `<prefix>/<id>-<slug of the title>`. No tracker writes.
