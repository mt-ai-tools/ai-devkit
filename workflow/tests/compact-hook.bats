bats_require_minimum_version 1.5.0

# Behavior tests for the compact note: the last reply of the main
# conversation decides, past the line the session is told and short of it
# nothing is said, a subagent's turn and a half-written line are passed over,
# a compaction counts until a reply follows it, a compaction written while the
# hook waits is seen, a reply buried under a large later line is still found,
# and a session that cannot be measured is told so, to tell the operator.
# Every note comes as the one JSON line in which an async hook's answer
# reaches the session.
#
# The hook is run from a copy of the kit laid as a plain folder into a
# throwaway git project, so each test hands it a settings file of its own.
setup() {
  # Git reads no config but the suite's own: a home of its own for the
  # inherited global level, and no system level.
  export HOME="$BATS_TEST_TMPDIR/home"
  export GIT_CONFIG_NOSYSTEM=1
  export GIT_AUTHOR_NAME=suite GIT_AUTHOR_EMAIL=suite@example.invalid
  export GIT_COMMITTER_NAME=suite GIT_COMMITTER_EMAIL=suite@example.invalid
  mkdir -p "$HOME"
  project="$BATS_TEST_TMPDIR/project"
  kit="$project/tools/kit"
  git init --quiet -b main "$project"
  git -C "$project" commit --quiet --allow-empty -m first
  mkdir -p "$kit"
  cp -R "$BATS_TEST_DIRNAME/.." "$kit/workflow"
  cp -R "$BATS_TEST_DIRNAME/../../lib" "$kit/lib"
  hook="$kit/workflow/hooks/compact-hook.sh"
  . "$kit/workflow/lib/words.sh"
  . "$kit/lib/readers/transcript.sh"
  . "$kit/lib/readers/config.sh"
  config="$project/aidk-config.env"
  settle_for 0
  transcript="$BATS_TEST_TMPDIR/session.jsonl"
  : >"$transcript"
}

# The hook waits the seconds given before it reads the transcript.
settle_for() {
  printf 'AIDK_WORKFLOW_COMPACT_SETTLE_SECONDS=%s\n' "$1" >"$config"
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

# The turn-start event for the transcript given.
event_for() {
  printf '{"hook_event_name":"UserPromptSubmit","session_id":"s1","transcript_path":"%s","prompt":"hi"}' "$1"
}

# The hook run on the turn-start event for the transcript given; the hook's
# answer is the output.
turn() {
  local event
  event="$(event_for "$1")"
  run --separate-stderr "$hook" <<<"$event"
}

# The note given, as Claude Code reads an async UserPromptSubmit hook's
# answer: these field names are Claude Code's, so they are spelled out here.
handed() {
  jq -nc --arg note "$1" '{hookSpecificOutput: {hookEventName: "UserPromptSubmit", additionalContext: $note}}'
}

# Only stdout is read: an async hook's stderr reaches nobody.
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

@test "a compaction written while the hook waits is told nothing" {
  settle_for 1
  reply 300000
  event="$(event_for "$transcript")"
  "$hook" <<<"$event" >"$BATS_TEST_TMPDIR/out" &
  waiting=$!
  sleep 0.3
  compaction
  status=0
  wait "$waiting" || status=$?
  output="$(cat "$BATS_TEST_TMPDIR/out")"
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

@test "settings that cannot be read are told to the session, with the reason, for the operator" {
  reply 300000
  settle_for soon
  turn "$transcript"
  reason="$(config_bad_number_note 1 AIDK_WORKFLOW_COMPACT_SETTLE_SECONDS soon)"
  told "$(compact_hook_no_settings_note "$reason")"
}
