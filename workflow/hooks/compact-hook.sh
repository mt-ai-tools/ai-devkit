#!/usr/bin/env bash
# Claude Code UserPromptSubmit hook — tells a session that has grown past the
# size worth compacting so, at every turn until it is compacted.
#
# A session cannot see its own size, and a check it has to remember to run
# is run only where the work hands it a moment: between built steps, never
# in a long discussion. Asked at every turn instead, no session is missed,
# and a check run as the session's own tool would re-read its whole context
# each time only to learn its size; here it costs no context at all. Short
# of the line nothing is printed. What the session does with the note is the
# workflow's to say, not this hook's.
#
# Hook contract (Claude Code): the hook runs async, in the background, so no
# turn waits for it. The event arrives as JSON on stdin, naming the session's
# transcript. A note goes out as one JSON line on stdout, whose
# additionalContext Claude Code adds to the session's context at the next
# turn after the hook ends; an async hook's plain stdout, its stderr and its
# status reach nobody. So a note arrives at a later turn than the prompt that
# measured it.
#
# The hook waits a settle time before it reads the transcript. Claude Code
# writes the transcript behind the conversation: a prompt typed while a
# compaction runs starts the hook a moment before the compaction's marker is
# written. Read at once, the transcript still ends in the reply from before
# the compaction, and a session just compacted is told it is worth
# compacting. The wait makes the hook async: in the foreground it would hold
# every prompt back by the settle time.
#
# Where the session cannot be measured, because the event names no
# transcript, the kit's settings cannot be read or the transcript cannot be
# read, the session is told so in the same JSON form, to tell the operator: a
# session never told it has grown long must not look like one still short.
set -euo pipefail
shopt -s inherit_errexit

here="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
tool_root="$(cd "$here/.." && pwd)"
. "$tool_root/../lib/readers/agent-event.sh"
. "$tool_root/../lib/readers/transcript.sh"
. "$tool_root/../lib/readers/config.sh"
. "$tool_root/lib/words.sh"

# The size past which a session is worth compacting at its next clean point.
# Every reply re-reads the whole context, so a long session's late turns
# cost the most; well short of this size, a compaction would buy little for
# the detail it drops. Lowered from a quarter of a million on trial, to see
# what earlier compaction saves; lowered again to 160k by the operator after
# history showed a compaction pays back within about 8 calls (2026-11-19).
SESSION_COMPACT_AT=160000

# The note given, handed to the session in the one form an async hook's
# answer reaches it.
hand_note() {
  jq -nc --arg note "$1" '{hookSpecificOutput: {hookEventName: "UserPromptSubmit", additionalContext: $note}}'
}

event="$(cat)"
transcript="$(agent_event_field "$event" transcript_path)"
if [ -z "$transcript" ]; then
  hand_note "$(compact_hook_no_transcript_note)"
  exit 0
fi
# A refusal prints only its reason, so the reason is all the answer holds.
if ! settle="$(get_config_number AIDK_WORKFLOW_COMPACT_SETTLE_SECONDS 2>&1)"; then
  hand_note "$(compact_hook_no_settings_note "$settle")"
  exit 0
fi
sleep "$settle"
# A session's first turn may come before its transcript is written; a
# session with nothing written yet is short.
[ -f "$transcript" ] || exit 0

if ! size="$(last_reply_size "$transcript" false)"; then
  hand_note "$(compact_hook_unreadable_note)"
  exit 0
fi
[ "${size:-0}" -gt "$SESSION_COMPACT_AT" ] || exit 0
hand_note "$(compact_hook_note "$size")"
