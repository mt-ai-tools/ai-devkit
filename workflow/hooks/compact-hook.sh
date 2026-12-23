#!/usr/bin/env bash
# Claude Code UserPromptSubmit hook — tells a session once that it has grown
# past the size worth compacting, and then says nothing until the session is
# measured short again.
#
# A session cannot see its own size, and a check it has to remember to run
# is run only where the work hands it a moment: between built steps, never
# in a long discussion. Asked at every turn instead, no session is missed,
# and a check run as the session's own tool would re-read its whole context
# each time only to learn its size; here it costs no context at all. Short
# of the line nothing is printed. What the session does with the note is the
# workflow's to say, not this hook's.
#
# Hook contract (Claude Code): the event arrives as JSON on stdin, naming the
# session and its transcript. A note goes out as one JSON line on stdout,
# whose additionalContext Claude Code adds to the session's context in the
# turn the prompt starts. The hook runs in the foreground: Claude Code hands
# an async hook's answer to the session only at the next turn, so a note
# measured just before a compaction arrived after it and read as false.
# Measuring takes about 0.06 s, on a transcript of 100 MB too.
#
# The note goes out once: the hook leaves a mark for the session, and while
# the mark stands it says nothing, whatever the size. A note at every turn
# left each session to remember where it last passed the note on, and
# sessions fail that.
#
# The mark stands until this hook measures the session short again, and
# only then does the hook delete it. Claude Code can write a compaction's
# marker into the transcript after it measures the prompt typed during the
# compaction, so that prompt still finds the long reply from before, and the
# mark keeps it quiet. A hook run when the compaction ends deleted the mark
# before that prompt was measured, and the prompt was given a false note
# (seen 2026-12-22).
#
# Where the session cannot be measured, because the event names no
# transcript or the transcript cannot be read, the session is told so in the
# same JSON form, to tell the operator: a session never told it has grown
# long must not look like one still short. For the same reason a mark that
# cannot be written does not hold the note back.
set -euo pipefail
shopt -s inherit_errexit

here="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
tool_root="$(cd "$here/.." && pwd)"
. "$tool_root/../lib/readers/agent-event.sh"
. "$tool_root/../lib/readers/transcript.sh"
. "$tool_root/lib/size-mark.sh"
. "$tool_root/lib/words.sh"

# The size past which a session is worth compacting at its next clean point.
# Every reply re-reads the whole context, so a long session's late turns
# cost the most; well short of this size, a compaction would buy little for
# the detail it drops. Lowered from a quarter of a million on trial, to see
# what earlier compaction saves; lowered again to 160k by the operator after
# history showed a compaction pays back within about 8 calls (2026-11-19).
SESSION_COMPACT_AT=160000

# The note given, handed to the session in the form a UserPromptSubmit
# hook's answer reaches it.
hand_note() {
  jq -nc --arg note "$1" '{hookSpecificOutput: {hookEventName: "UserPromptSubmit", additionalContext: $note}}'
}

event="$(cat)"
transcript="$(agent_event_field "$event" transcript_path)"
if [ -z "$transcript" ]; then
  hand_note "$(compact_hook_no_transcript_note)"
  exit 0
fi
# A session's first turn may come before its transcript is written; a
# session with nothing written yet is short.
[ -f "$transcript" ] || exit 0

if ! size="$(last_reply_size "$transcript" false)"; then
  hand_note "$(compact_hook_unreadable_note)"
  exit 0
fi

# A session id that is not plainly a name gets no mark, so it is told at
# every turn past the line.
mark="$(size_mark "$(agent_event_field "$event" session_id)")" || mark=""
if [ "${size:-0}" -le "$SESSION_COMPACT_AT" ]; then
  # A mark that cannot be deleted would hold back every later note, so the
  # session is told, for the operator.
  [ -z "$mark" ] || rm -f "$mark" 2>/dev/null || hand_note "$(compact_hook_stuck_mark_note)"
  exit 0
fi
[ -z "$mark" ] || [ ! -e "$mark" ] || exit 0
hand_note "$(compact_hook_note "$size")"
if [ -n "$mark" ]; then
  mkdir -p "$(dirname "$mark")" && : >"$mark" || true
fi
