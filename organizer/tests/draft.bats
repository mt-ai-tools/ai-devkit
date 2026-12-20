# shellcheck disable=SC2154 # The throwaway project's variables are set by the setup the suite loads.
bats_require_minimum_version 1.5.0

# Behavior tests for the draft command: a draft written into its level, in the
# shape the check holds a draft to, then counted and listed; every refusal
# writing nothing; and a file already standing never overwritten, whoever put
# it there first.

load project

setup() {
  setup_project
  place aidk-plans
  brief p2-required a-brief "A brief." "[]" "[aidk-plans]" "[]"
  draft p3-conditional an-item "An item."
}

# Every entry of a level folder, hidden ones too, one per line.
level_entries() {
  ls -A "$plans/$1"
}

# The draft's header lines are spelled as the header reader and the check
# read them, since they are the form another part of the kit reads back.
@test "a draft is written into its level, from the summary and text its file hands in, and its path printed" {
  hand_in $'Something broke.\n# Something broke today\n\nThe item\'s own lines.\nTwo of them.'
  run --separate-stderr organizer draft p4-optional new-item session-1 "$input"
  [ "$status" -eq 0 ]
  [ -z "$stderr" ]
  [ "$output" = "$plans/p4-optional/new-item.md" ]
  content="$(cat "$plans/p4-optional/new-item.md")"
  [ "$content" = $'---\nsummary: Something broke.\ndraft: true\nwritten-by: session-1\n---\n\n# Something broke today\n\nThe item\'s own lines.\nTwo of them.' ]
  entries="$(level_entries p4-optional)"
  [ "$entries" = "new-item.md" ]
}

@test "a draft written passes the check, and is counted by the list and shown by drafts" {
  hand_in $'Something broke.\n# Something broke today'
  run organizer draft p4-optional new-item session-1 "$input"
  [ "$status" -eq 0 ]
  run --separate-stderr organizer check
  [ "$status" -eq 0 ]
  [ -z "$output" ]
  run --separate-stderr organizer list
  [ "$status" -eq 0 ]
  expected="$(list_unwritten_heading)"
  expected+=$'\n'"$(list_unwritten_count_line p1-critical 0)"
  expected+=$'\n'"$(list_unwritten_count_line p2-required 0)"
  expected+=$'\n'"$(list_unwritten_named_line p3-conditional 1 an-item)"
  expected+=$'\n'"$(list_unwritten_count_line p4-optional 1)"
  expected+=$'\n'"$(list_unwritten_count_line p5-delayed 0)"
  [[ "$output" == *"$expected" ]]
  run --separate-stderr organizer drafts
  [ "$status" -eq 0 ]
  expected="$(drafts_line an-item p3-conditional "An item.")"
  expected+=$'\n'"$(drafts_line new-item p4-optional "Something broke.")"
  [ "$output" = "$expected" ]
}

@test "a draft may be a summary and a title alone" {
  hand_in $'Bare.\n# Bare'
  run organizer draft p4-optional bare session-1 "$input"
  [ "$status" -eq 0 ]
  content="$(cat "$plans/p4-optional/bare.md")"
  [ "$content" = $'---\nsummary: Bare.\ndraft: true\nwritten-by: session-1\n---\n\n# Bare' ]
}

@test "a level that is not one of the levels is refused, and nothing is written" {
  meanings="p1-critical (broken or blocking work today); p2-required (must land before the next release); p3-conditional (waits on a named trigger, which the brief or draft writes down); p4-optional (nice to have, may never be built, or a gap the operator chose to leave); p5-delayed (will be built, but other work comes first)"
  for level in p2-requried ../p1-critical "" P1-CRITICAL; do
    hand_in $'S.\n# T'
    run --separate-stderr organizer draft "$level" new-item session-1 "$input"
    [ "$status" -eq 1 ]
    [ -z "$output" ]
    expected="$(refuse_bad_level_note "$level" "$meanings")"
    [ "$stderr" = "$expected" ]
  done
  hidden="$(find "$project" -name 'new-item*')"
  [ -z "$hidden" ]
}

@test "a draft may be written into any level" {
  for level in p1-critical p2-required p3-conditional; do
    hand_in $'S.\n# T'
    run --separate-stderr organizer draft "$level" "new-$level" session-1 "$input"
    [ "$status" -eq 0 ]
    [ -f "$plans/$level/new-$level.md" ]
  done
}

@test "a name that is no brief's name is refused, and nothing is written" {
  for name in ../x a/b .hidden -option Upper "" a.md; do
    hand_in $'S.\n# T'
    run --separate-stderr organizer draft p3-conditional "$name" session-1 "$input"
    [ "$status" -eq 1 ]
    [ -z "$output" ]
    expected="$(refuse_bad_name_note "$name")"
    [ "$stderr" = "$expected" ]
  done
  entries="$(level_entries p3-conditional)"
  [ "$entries" = "an-item.md" ]
}

@test "a session that is no session id is refused, and nothing is written" {
  for session in "two words" ../x "" $'line\nbreak' "under_score"; do
    hand_in $'S.\n# T'
    run --separate-stderr organizer draft p4-optional new-item "$session" "$input"
    [ "$status" -eq 1 ]
    [ -z "$output" ]
    expected="$(refuse_bad_session_note "$session")"
    [ "$stderr" = "$expected" ]
  done
  entries="$(level_entries p4-optional)"
  [ -z "$entries" ]
}

@test "a name already standing in any level is refused, naming the level, and the file is left as it was" {
  cp "$plans/p3-conditional/an-item.md" "$BATS_TEST_TMPDIR/an-item.md"
  hand_in $'S.\n# T'
  run --separate-stderr organizer draft p4-optional an-item session-1 "$input"
  [ "$status" -eq 1 ]
  [ -z "$output" ]
  expected="$(refuse_draft_name_taken_note an-item p3-conditional)"
  [ "$stderr" = "$expected" ]
  hand_in $'S.\n# T'
  run --separate-stderr organizer draft p3-conditional an-item session-1 "$input"
  [ "$status" -eq 1 ]
  expected="$(refuse_draft_name_taken_note an-item p3-conditional)"
  [ "$stderr" = "$expected" ]
  cmp "$plans/p3-conditional/an-item.md" "$BATS_TEST_TMPDIR/an-item.md"
  hand_in $'S.\n# T'
  run --separate-stderr organizer draft p4-optional a-brief session-1 "$input"
  [ "$status" -eq 1 ]
  expected="$(refuse_draft_name_taken_note a-brief p2-required)"
  [ "$stderr" = "$expected" ]
  entries="$(level_entries p4-optional)"
  [ -z "$entries" ]
}

@test "a name lying directly in the briefs folder is refused, and nothing is written" {
  printf -- '---\nsummary: Flat.\ndraft: true\n---\n' >"$plans/flat.md"
  hand_in $'S.\n# T'
  run --separate-stderr organizer draft p3-conditional flat session-1 "$input"
  [ "$status" -eq 1 ]
  [ -z "$output" ]
  expected="$(refuse_draft_name_in_no_level_note flat)"
  [ "$stderr" = "$expected" ]
  entries="$(level_entries p3-conditional)"
  [ "$entries" = "an-item.md" ]
}

@test "a missing level folder is refused and never made" {
  rmdir "$plans/p4-optional"
  hand_in $'S.\n# T'
  run --separate-stderr organizer draft p4-optional new-item session-1 "$input"
  [ "$status" -eq 1 ]
  [ -z "$output" ]
  expected="$(refuse_no_level_folder_note p4-optional "$plans")"
  [ "$stderr" = "$expected" ]
  [ ! -e "$plans/p4-optional" ]
}

@test "no summary handed in is refused, and nothing is written" {
  for text in "" $'\n# T' ; do
    hand_in "$text"
    run --separate-stderr organizer draft p4-optional new-item session-1 "$input"
    [ "$status" -eq 1 ]
    [ -z "$output" ]
    expected="$(refuse_draft_no_summary_note)"
    [ "$stderr" = "$expected" ]
  done
  : >"$input"
  run --separate-stderr organizer draft p4-optional new-item session-1 "$input"
  [ "$status" -eq 1 ]
  expected="$(refuse_draft_no_summary_note)"
  [ "$stderr" = "$expected" ]
  entries="$(level_entries p4-optional)"
  [ -z "$entries" ]
}

# Each the header could not hold: a folded marker, a leading space the reader
# drops, and control characters, among them a line ending from another system
# and the separator the organizer's own rows are parted by.
@test "a summary the header cannot hold as written is refused, and nothing is written" {
  for summary in '>' '|-' '>+2' ' Leading space.' '   ' $'Tab\there.' $'Ends in a return.\r' $'Unit\037separator.'; do
    hand_in "$summary"$'\n# T'
    run --separate-stderr organizer draft p4-optional new-item session-1 "$input"
    [ "$status" -eq 1 ]
    [ -z "$output" ]
    expected="$(refuse_draft_bad_summary_note)"
    [ "$stderr" = "$expected" ]
  done
  entries="$(level_entries p4-optional)"
  [ -z "$entries" ]
}

# A summary carried over two lines reads its second as the text, which then
# opens with no title.
@test "text that does not open with its title line is refused, a summary over two lines among them" {
  for text in "" "Body." "#Title" "# " "## Title" $'Summary, continued.\n# T'; do
    hand_in "Summary."$'\n'"$text"
    run --separate-stderr organizer draft p4-optional new-item session-1 "$input"
    [ "$status" -eq 1 ]
    [ -z "$output" ]
    expected="$(refuse_draft_no_title_note)"
    [ "$stderr" = "$expected" ]
  done
  hand_in "Summary only."
  run --separate-stderr organizer draft p4-optional new-item session-1 "$input"
  [ "$status" -eq 1 ]
  expected="$(refuse_draft_no_title_note)"
  [ "$stderr" = "$expected" ]
  entries="$(level_entries p4-optional)"
  [ -z "$entries" ]
}

# Two sessions racing for one name: an `ln` of the suite's own, first on the
# organizer's path, lets the other session's file land first, after every
# check has passed, then links as the real one would.
@test "a file put in place by another session after the checks is never overwritten, and no hidden copy is left" {
  real_ln="$(command -v ln)"
  # shellcheck disable=SC2016 # The fake's own bash expands these, not the test.
  printf '#!/usr/bin/env bash\nprintf "theirs\\n" >"$2"\nexec %s "$@"\n' "$real_ln" >"$fakebin/ln"
  chmod +x "$fakebin/ln"
  hand_in $'Mine.\n# Mine'
  run --separate-stderr organizer draft p4-optional new-item session-1 "$input"
  [ "$status" -eq 1 ]
  [ -z "$output" ]
  expected="$(refuse_draft_name_taken_note new-item p4-optional)"
  [ "$stderr" = "$expected" ]
  content="$(cat "$plans/p4-optional/new-item.md")"
  [ "$content" = "theirs" ]
  entries="$(level_entries p4-optional)"
  [ "$entries" = "new-item.md" ]
}

@test "a draft that cannot be linked into place is refused in words, leaving nothing" {
  printf '#!/usr/bin/env bash\nexit 1\n' >"$fakebin/ln"
  chmod +x "$fakebin/ln"
  hand_in $'S.\n# T'
  run --separate-stderr organizer draft p4-optional new-item session-1 "$input"
  [ "$status" -eq 1 ]
  [ -z "$output" ]
  expected="$(refuse_draft_not_written_note "$plans/p4-optional/new-item.md")"
  [ "$stderr" = "$expected" ]
  entries="$(level_entries p4-optional)"
  [ -z "$entries" ]
}

@test "a level folder that cannot be written is refused in words, leaving nothing" {
  chmod 555 "$plans/p4-optional"
  hand_in $'S.\n# T'
  run --separate-stderr organizer draft p4-optional new-item session-1 "$input"
  chmod u+w "$plans/p4-optional"
  [ "$status" -eq 1 ]
  [ -z "$output" ]
  expected="$(refuse_draft_not_written_note "$plans/p4-optional/new-item.md")"
  [ "$stderr" = "$expected" ]
  entries="$(level_entries p4-optional)"
  [ -z "$entries" ]
}

@test "a file that is missing, and one that cannot be read, are each refused in words, and nothing is written" {
  run --separate-stderr organizer draft p4-optional new-item session-1 "$BATS_TEST_TMPDIR/missing.md"
  [ "$status" -eq 1 ]
  [ -z "$output" ]
  expected="$(refuse_draft_no_file_note "$BATS_TEST_TMPDIR/missing.md")"
  [ "$stderr" = "$expected" ]
  hand_in $'S.\n# T'
  chmod 000 "$input"
  run --separate-stderr organizer draft p4-optional new-item session-1 "$input"
  chmod 644 "$input"
  [ "$status" -eq 1 ]
  [ -z "$output" ]
  expected="$(refuse_draft_unreadable_file_note "$input")"
  [ "$stderr" = "$expected" ]
  entries="$(level_entries p4-optional)"
  [ -z "$entries" ]
}

# Standard input is a plain file here, as a redirection makes it, so only the
# command shutting it off keeps /dev/stdin from handing the text in.
@test "a file named /dev/stdin hands in nothing, and is refused as one that cannot be read" {
  hand_in $'S.\n# T'
  run --separate-stderr organizer draft p4-optional new-item session-1 /dev/stdin <"$input"
  [ "$status" -eq 1 ]
  [ -z "$output" ]
  expected="$(refuse_draft_unreadable_file_note /dev/stdin)"
  [ "$stderr" = "$expected" ]
  entries="$(level_entries p4-optional)"
  [ -z "$entries" ]
}

@test "a call that names no file, with the text on its standard input, is refused with the usage, and nothing is written" {
  run --separate-stderr organizer draft p4-optional new-item session-1 <<<$'S.\n# T'
  [ "$status" -eq 1 ]
  [ -z "$output" ]
  expected="$(refuse_usage_note)"
  [ "$stderr" = "$expected" ]
  entries="$(level_entries p4-optional)"
  [ -z "$entries" ]
}

@test "a level, a name or a session missing, or one more argument, is refused with the usage" {
  hand_in $'S.\n# T'
  for args in "p4-optional" "p4-optional new-item" "p4-optional new-item session-1 $input extra"; do
    # shellcheck disable=SC2086 # Split on purpose: each case is its own count of arguments.
    run --separate-stderr organizer draft $args
    [ "$status" -eq 1 ]
    expected="$(refuse_usage_note)"
    [ "$stderr" = "$expected" ]
  done
  entries="$(level_entries p4-optional)"
  [ -z "$entries" ]
}
