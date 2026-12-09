# Final PR (integration flow)

Part of the `ticket-batch` skill. Section names in italics that are not in this file: see the map in `SKILL.md`.

Integration flow only. The stacked flow has none: the top PR of each wave's stack plays its part. The direct flow has none either. The pull request from the integration branch to the default branch, which a human merges and you never do. Open it right after the **first** merge of the batch: before that the two branches are the same commit and GitHub refuses a pull request with nothing in it. Open it as a **draft** and keep it a draft until Phase 5: GitHub refuses to merge a draft. Where the repository has no draft PRs, open a normal one whose title starts with `[do not merge]`. Its body, until Phase 5, says that the batch is in progress, which tickets are still running, and what merging it now does: the tickets merged so far ship, the ticket PRs still open are retargeted to the default branch (and, with branch auto-delete, the integration branch disappears), and the batch then asks how to go on (see *Final PR merged early*).

Its title is `Batch <name>: <ids of the merged tickets>`, rewritten after every merge and every revert. It names merged tickets only, never a planned or `held` one: the tracker links a ticket to this PR through its id, and merging or deploying this PR must not move a ticket whose code is not in it.

## Final PR merged early

A human may merge the final PR before the batch ends, often to ship the tickets merged so far. Read its state (`gh pr view <final> --json state`) before each ticket starts, on each agent report, and in the *Merge guard*. Once it is `MERGED` (or `CLOSED`) while tickets remain:

1. Merge nothing, start no agent, and convert every open ticket PR of this batch to draft (`gh pr ready --undo <pr>`): GitHub may have retargeted them to the default branch, where a merge would skip the batch. Running agents finish their current step; their pushes to their own branches are harmless.
2. Record in the state file which tickets the merged final PR shipped, then ask one question:
   - **Continue in this batch**: push a new integration branch at the current tip of `origin/<default>` (the same name when GitHub deleted it, else `<integration>-2`), record its tip, retarget the open ticket PRs to it, mark them ready again, and bring each ticket up to date as in step 1 of 3.4. A new final PR opens after the next merge; its title names only the tickets it will ship.
   - **Switch the rest to the direct flow**: the remaining tickets go on as in 3.6, each merge into the default branch after its own yes.
   - **Stop**: as *Abort*, except that the ticket PRs stay open as drafts. The final message lists them, so they can be carried over with `--from`.
