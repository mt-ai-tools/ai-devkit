#!/usr/bin/env bash
# Claude Code before-tool hook for the shell — asks the operator before a
# shell command that may write into a folder the project's settings ask
# about before an edit.
#
# The project lists in its settings the files an edit may change only on
# the operator's yes (permissions.ask, as Edit(<path>)). That question is
# asked of the editing tool alone, so the same change made by a shell
# command went through unseen. This asks it there too. A guard, not a
# fence: it reads the command's words, so a command that writes through a
# path it never spells still passes.
#
# Hook contract (Claude Code): the event arrives as JSON on stdin; the
# question goes back as JSON on stdout, with its reason. Silent for every
# other command.
set -euo pipefail
shopt -s inherit_errexit

here="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
tool_root="$(cd "$here/.." && pwd)"
. "$tool_root/../lib/readers/agent-event.sh"

ask() {
  jq -n --arg reason "$1" '{
    hookSpecificOutput: {hookEventName: "PreToolUse", permissionDecision: "ask", permissionDecisionReason: $reason}
  }'
  exit 0
}

event="$(cat)"
command="$(agent_event_tool_input "$event" command)"
[ -n "$command" ] || exit 0
cwd="$(agent_event_field "$event" cwd)"

# Words that change a file: an in-place edit, a redirect into a file, and
# the programs that make, move, copy, remove or patch one. A redirect into
# /dev/null or onto another stream writes no file, so it is taken out first.
# shellcheck disable=SC2016 # A backtick here is a character the pattern matches, never run.
writes='(^|[;&|(` ])(sed|perl)( +-[^ ]*)* +-[a-zA-Z]*i|--in-place|>|(^|[;&|(` ])(tee|mv|cp|rm|rmdir|mkdir|touch|truncate|ln|install|patch|dd|rsync|chmod)( |$)|git( +-C +[^ ]+)? +(apply|checkout|restore|stash|reset +--hard)'
kept="$(sed -E 's#[0-9&]*>>? *(/dev/null|&[0-9-])##g' <<<"$command")"
grep -qE -- "$writes" <<<"$kept" || exit 0

project="${CLAUDE_PROJECT_DIR:-}"
settings="$project/.claude/settings.json"
# Settings that cannot be read leave the guarded places unknown: ask.
guarded="$(jq -r '.permissions.ask[]? | select(startswith("Edit(")) | .[5:-1]' "$settings" 2>/dev/null)" ||
  ask "The project's settings could not be read, so this command may write where an edit needs the operator's yes."

while IFS= read -r pattern; do
  [ -n "$pattern" ] || continue
  # Edit(./tools/kit/**) guards tools/kit; the spelling the command uses is
  # either that relative path or the same path under the project folder.
  place="${pattern#./}"
  place="${place%/\*\*}"
  absolute="$project/$place"
  if grep -qF -- "$place" <<<"$command" || [[ "$cwd/" == "$absolute/"* ]]; then
    ask "This shell command may write into $place, which the project's settings change only on the operator's yes."
  fi
done <<<"$guarded"
