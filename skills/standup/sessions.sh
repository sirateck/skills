#!/usr/bin/env bash
# Print the Claude Code sessions of a project active since a date:
# per session, its title and each user prompt with the start of the reply that ended that turn.
# Usage: sessions.sh <project root> <YYYY-MM-DD> [max sessions, default 20]
set -euo pipefail

root=${1:?project root}
since=${2:?YYYY-MM-DD}
max=${3:-20}

command -v jq >/dev/null || { echo "jq not found: sessions skipped"; exit 0; }

base="$HOME/.claude/projects/$(printf %s "$root" | sed 's/[^A-Za-z0-9]/-/g')"
files=$(find "$base" "$base"--claude-worktrees-* -maxdepth 1 -name '*.jsonl' -newermt "$since" 2>/dev/null \
  | xargs ls -t 2>/dev/null || true)
[ -n "$files" ] || { echo "No session transcripts since $since"; exit 0; }

total=$(printf '%s\n' "$files" | wc -l | tr -d ' ')
printf '%s\n' "$files" | head -n "$max" | while IFS= read -r f; do
  jq -rs --arg since "$since" '
    def text: if type == "string" then . else (map(select(.type == "text") | .text) | join(" ")) end;
    def prompt:
      if startswith("<command-name>") or startswith("<command-message>") then
        (capture("<command-name>(?<n>[^<]*)"; "s").n) + " " + ((capture("<command-args>(?<a>[^<]*)"; "s").a) // "")
      elif startswith("<") then empty
      else . end;
    def flat($n): gsub("\\s+"; " ")[0:$n];
    [.[] | select((.timestamp // "") >= $since and (.isSidechain | not))] as $e
    | (reduce $e[] as $x ([];
        if $x.type == "user" and ($x.isMeta | not) then
          ([$x.message.content | text | prompt | select(length > 0)][0]) as $p
          | if $p then . + [{p: ($p | flat(160)), a: ""}] else . end
        elif $x.type == "assistant" and length > 0 then
          ($x.message.content | text) as $t
          | if ($t | length) > 0 then .[-1].a = ($t | flat(200)) else . end
        else . end)) as $turns
    | select($turns | length > 0)
    | ([.[] | select(.type == "custom-title") | .customTitle] | last // "untitled") as $title
    | "## \($title) · \($e[0].timestamp[0:16])–\($e[-1].timestamp[11:16]) UTC"
      + (if ($turns | length) > 6 then " · last 6 of \($turns | length) turns" else "" end) + "\n"
      + ($turns[-6:] | map("> \(.p)\n  → \(.a)") | join("\n")) + "\n"
  ' "$f"
done
[ "$total" -le "$max" ] || echo "($((total - max)) older sessions left out)"
