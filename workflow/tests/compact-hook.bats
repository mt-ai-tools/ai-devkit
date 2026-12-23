bats_require_minimum_version 1.5.0

# Behavior tests for the compact note: the last reply of the main
# conversation decides, past the line the session is told and short of it
# nothing is said, a subagent's turn and a half-written line are passed over,
# a compaction counts until a reply follows it, a reply buried under a large
# later line is still found, and a session that cannot be measured is told
# so, to tell the operator. A session told is told nothing more until it is
# measured short again, which deletes its mark. Every note comes as the one
# JSON line in which a UserPromptSubmit hook's answer reaches the session.
#
# The hook is run from a copy of the kit laid as a plain folder.
setup() {
  kit="$BATS_TEST_TMPDIR/kit"
  mkdir -p "$kit"
  cp -R "$BATS_TEST_DIRNAME/.." "$kit/workflow"
  cp -R "$BATS_TEST_DIRNAME/../../lib" "$kit/lib"
  hook="$kit/workflow/hooks/compact-hook.sh"
  export TMPDIR="$BATS_TEST_TMPDIR"
  . "$kit/workflow/lib/size-mark.sh"
  . "$kit/workflow/lib/words.sh"
  . "$kit/lib/readers/transcript.sh"
  transcript="$BATS_TEST_TMPDIR/session.jsonl"
  : >"$transcript"
}

# One reply of the main conversation, carrying a context of the size given,
# split across the three parts a reply's usage reports.
reply() {
  local third=$(($1 / 3))
  printf '{"type":"assistant","message":{"usage":{"input_tokens":%s,"cache_read_input_tokens":%s,"cache_creation_input_tokens":%s}}}\n' \
    "$third" "$third" "$(($1 - 2 * third))" >>"$transcript"
}

subagent_reply() {
  printf '{"type":"assistant","isSidechain":true,"message":{"usage":{"input_tokens":%s}}}\n' "$1" >>"$transcript"
}

compaction() {
  printf '{"type":"system","subtype":"compact_boundary"}\n' >>"$transcript"
}

# The turn-start event for the transcript given, in the session given or s1.
event_for() {
  printf '{"hook_event_name":"UserPromptSubmit","session_id":"%s","transcript_path":"%s","prompt":"hi"}' "${2:-s1}" "$1"
}

# The hook run on the turn-start event for the transcript given, in the
# session given or s1; the hook's answer is the output.
turn() {
  local event
  event="$(event_for "$1" "${2:-}")"
  run --separate-stderr "$hook" <<<"$event"
}

# The note given, as Claude Code reads a UserPromptSubmit hook's answer: these field names are Claude Code's, so they are spelled out here.
handed() {
  jq -nc --arg note "$1" '{hookSpecificOutput: {hookEventName: "UserPromptSubmit", additionalContext: $note}}'
}

# Only stdout is read: at status 0 a hook's stderr reaches no session.
told() {
  [ "$status" -eq 0 ]
  [ "$output" = "$(handed "$1")" ]
}

told_nothing() {
  [ "$status" -eq 0 ]
  [ -z "$output" ]
}

@test "the last reply decides, so a compacted session is told nothing again" {
  reply 400000
  reply 30000
  turn "$transcript"
  told_nothing
}

@test "a compaction with no reply after it yet is told nothing" {
  reply 205000
  compaction
  turn "$transcript"
  told_nothing
}

@test "a reply after a compaction decides again" {
  reply 205000
  compaction
  reply 170000
  turn "$transcript"
  told "$(compact_hook_note 170000)"
}

@test "a session exactly at the line is told nothing" {
  reply 160000
  turn "$transcript"
  told_nothing
}

@test "a session one past the line is told" {
  reply 160001
  turn "$transcript"
  told "$(compact_hook_note 160001)"
}

@test "a subagent's turn is left out" {
  reply 100000
  subagent_reply 900000
  turn "$transcript"
  told_nothing
}

@test "a half-written last line is passed over" {
  reply 260000
  printf '{"type":"assistant","message":{"usa' >>"$transcript"
  turn "$transcript"
  told "$(compact_hook_note 260000)"
}

@test "a reply followed by more than the end that is read first is still found" {
  reply 270000
  head -c "$((TRANSCRIPT_TAIL_BYTES + 1000))" /dev/zero | tr '\0' 'x' >>"$transcript"
  printf '\n' >>"$transcript"
  turn "$transcript"
  told "$(compact_hook_note 270000)"
}

@test "a session with no transcript written yet is told nothing" {
  turn "$BATS_TEST_TMPDIR/not-yet.jsonl"
  told_nothing
}

@test "an event naming no transcript is told to the session, for the operator" {
  run --separate-stderr "$hook" <<<'{"hook_event_name":"UserPromptSubmit","session_id":"s1"}'
  told "$(compact_hook_no_transcript_note)"
}

@test "a transcript that cannot be read is told to the session, for the operator" {
  reply 300000
  chmod a-r "$transcript"
  turn "$transcript"
  told "$(compact_hook_unreadable_note)"
}

@test "a session told is told nothing more, whatever its size, while its mark stands" {
  reply 200000
  turn "$transcript"
  told "$(compact_hook_note 200000)"
  reply 900000
  turn "$transcript"
  told_nothing
}

@test "a session measured short again clears its mark" {
  reply 200000
  turn "$transcript"
  told "$(compact_hook_note 200000)"
  reply 50000
  turn "$transcript"
  told_nothing
  reply 200000
  turn "$transcript"
  told "$(compact_hook_note 200000)"
}

@test "a mark that cannot be deleted is told to the session, for the operator" {
  reply 200000
  turn "$transcript"
  mark="$(size_mark s1)"
  chmod a-w "$(dirname "$mark")"
  reply 50000
  turn "$transcript"
  chmod u+w "$(dirname "$mark")"
  told "$(compact_hook_stuck_mark_note)"
}

@test "a mark that cannot be written still gives the note" {
  reply 200000
  mark="$(size_mark s1)"
  printf 'not a folder\n' >"$(dirname "$mark")"
  turn "$transcript"
  told "$(compact_hook_note 200000)"
}

@test "a session whose id is not plainly a name is told at every turn past the line" {
  reply 200000
  turn "$transcript" ../x
  told "$(compact_hook_note 200000)"
  reply 210000
  turn "$transcript" ../x
  told "$(compact_hook_note 210000)"
}
