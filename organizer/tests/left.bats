bats_require_minimum_version 1.5.0

# Behavior tests for what a session leaves behind: every standing brief and
# draft it wrote, and every one it holds taken, each once, in name order;
# refused whole wherever an answer could leave one out.

load project

setup() {
  setup_project
  place aidk-plans
  brief p2-required mine "Mine." "[]" "[aidk-plans]" "[]" session-1
  draft p4-optional my-item "My item." session-1
  brief p2-required theirs "Theirs." "[]" "[aidk-plans]" "[]" session-2
  brief p2-required unsigned "Unsigned." "[]" "[aidk-plans]" "[]"
}

@test "the briefs and drafts a session wrote are listed with where they stand, in name order" {
  run --separate-stderr organizer left session-1
  [ "$status" -eq 0 ]
  [ -z "$stderr" ]
  [ "$output" = "mine"$'\t'"$(left_brief_at_words p2-required)"$'\n'"my-item"$'\t'"$(left_draft_at_words p4-optional)" ]
}

@test "a taken one is listed once, as taken by its holder, whichever session that is" {
  mark mine session-1 "$now"
  mark my-item session-3 "$now"
  mark unsigned session-1 "$now"
  mark theirs session-2 "$now"
  run --separate-stderr organizer left session-1
  [ "$status" -eq 0 ]
  [ "$output" = "mine"$'\t'"$(left_taken_words session-1)"$'\n'"my-item"$'\t'"$(left_taken_words session-3)"$'\n'"unsigned"$'\t'"$(left_taken_words session-1)" ]
}

@test "a taken name lying in two levels is still one line" {
  brief p1-critical my-item "Twice." "[]" "[aidk-plans]" "[]" session-1
  mark my-item session-2 "$now"
  run --separate-stderr organizer left session-1
  [ "$status" -eq 0 ]
  [ "$output" = "mine"$'\t'"$(left_brief_at_words p2-required)"$'\n'"my-item"$'\t'"$(left_taken_words session-2)" ]
}

@test "a session that wrote and holds nothing lists nothing" {
  run --separate-stderr organizer left session-9
  [ "$status" -eq 0 ]
  [ -z "$output" ]
  rm -rf "$marks"
  run --separate-stderr organizer left session-9
  [ "$status" -eq 0 ]
  [ -z "$output" ]
}

@test "a finished brief, its mark left behind, is not listed" {
  mark gone session-1 "$now"
  run --separate-stderr organizer left session-1
  [ "$status" -eq 0 ]
  [ "$output" = "mine"$'\t'"$(left_brief_at_words p2-required)"$'\n'"my-item"$'\t'"$(left_draft_at_words p4-optional)" ]
}

@test "one lying in no level is listed as in no level" {
  printf -- '---\nsummary: Flat.\ndraft: true\nwritten-by: session-1\n---\n' >"$plans/flat.md"
  run --separate-stderr organizer left session-1
  [ "$status" -eq 0 ]
  [ "$output" = "flat"$'\t'"$(left_draft_in_no_level_words)"$'\n'"mine"$'\t'"$(left_brief_at_words p2-required)"$'\n'"my-item"$'\t'"$(left_draft_at_words p4-optional)" ]
}

@test "a session that is no session id is refused" {
  for session in "two words" ../x ""; do
    run --separate-stderr organizer left "$session"
    [ "$status" -eq 1 ]
    [ -z "$output" ]
    [ "$stderr" = "$(refuse_bad_session_note "$session")" ]
  done
}

@test "a mark whose holder cannot be read is refused, whoever it might be" {
  mkdir -p "$marks"
  printf 'garbage\n' >"$marks/theirs"
  run --separate-stderr organizer left session-1
  [ "$status" -eq 1 ]
  [ -z "$output" ]
  [ "$stderr" = "$(refuse_left_mark_unreadable_note theirs)" ]
}

@test "a brief whose written-by cannot be read is refused, whoever wrote it" {
  brief p2-required unreadable "Unreadable." "[]" "[aidk-plans]" "[]" "two words"
  run --separate-stderr organizer left session-1
  [ "$status" -eq 1 ]
  [ -z "$output" ]
  [ "$stderr" = "$(refuse_left_writer_unreadable_note unreadable)" ]
}

@test "a marks folder that cannot be read is refused with the reason" {
  mkdir -p "$marks"
  chmod 000 "$marks"
  run --separate-stderr organizer left session-1
  chmod u+rwx "$marks"
  [ "$status" -eq 1 ]
  [ -z "$output" ]
  [ "$stderr" = "$(refuse_marks_unreadable_note "$marks")" ]
}

@test "a session missing, or one more argument, is refused with the usage" {
  for args in "" "session-1 extra"; do
    # shellcheck disable=SC2086
    run --separate-stderr organizer left $args
    [ "$status" -eq 1 ]
    [ "$stderr" = "$(refuse_usage_note)" ]
  done
}
