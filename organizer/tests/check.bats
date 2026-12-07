# shellcheck disable=SC2154 # The throwaway project's variables are set by the setup the suite loads.
bats_require_minimum_version 1.5.0

# Behavior tests for the header check: every way a header can be wrong is
# named, one line per problem naming the brief, and a clean folder is silent.

load project

setup() {
  setup_project
  . "$lib/../../lib/readers/header.sh"
  place aidk-plans
  place monoframe
}

@test "a clean folder passes in silence" {
  brief p2-required one "One." "[]" "[aidk-plans]" "[monoframe/mf-new]"
  brief p2-required two "Two." "[one]" "[monoframe, aidk-plans]" "[]"
  run organizer check
  [ "$status" -eq 0 ]
  [ -z "$output" ]
}

@test "a missing or empty field is named, each on its own line" {
  printf -- '---\nsummary:\nafter: []\n---\n# No lists\n' >"$plans/p2-required/thin.md"
  printf '# No header at all\n' >"$plans/p2-required/bare.md"
  run organizer check
  [ "$status" -eq 1 ]
  expected="$(problem_missing_field_note bare summary)"
  expected+=$'\n'"$(problem_missing_field_note bare after)"
  expected+=$'\n'"$(problem_missing_field_note bare touches)"
  expected+=$'\n'"$(problem_missing_field_note bare creates)"
  expected+=$'\n'"$(problem_missing_field_note thin summary)"
  expected+=$'\n'"$(problem_missing_field_note thin touches)"
  expected+=$'\n'"$(problem_missing_field_note thin creates)"
  [ "$output" = "$expected" ]
}

@test "a list not written in brackets is refused, never guessed at" {
  brief p2-required loose "Loose." "one, two" "[aidk-plans" "[]"
  run organizer check
  [ "$status" -eq 1 ]
  expected="$(problem_not_a_list_note loose after)"
  [[ "$output" == *"$expected"* ]]
  expected="$(problem_not_a_list_note loose touches)"
  [[ "$output" == *"$expected"* ]]
}

@test "a folded summary is refused" {
  brief p2-required folded ">" "[]" "[aidk-plans]" "[]"
  run organizer check
  [ "$status" -eq 1 ]
  expected="$(problem_folded_summary_note folded)"
  [ "$output" = "$expected" ]
}

@test "a header value holding the rows' separator is refused once, naming the brief, never read shifted" {
  brief p2-required one "One." "[]" "[aidk-plans]" "[]"
  brief p2-required split "Half"$'\037'"half." "[]" "[aidk-plans]" "[]"
  for command in check list; do
    run --separate-stderr organizer "$command"
    [ "$status" -eq 1 ]
    [ -z "$output" ]
    expected="$(refuse_row_unreadable_note split)"
    [ "$stderr" = "$expected" ]
  done
}

@test "the separator's refusal names the separator by its code" {
  code="$(printf '0x%02X' "'$HEADER_US")"
  note="$(refuse_row_unreadable_note split)"
  [[ "$note" == *"(the control character $code)"* ]]
}

@test "an after name with no brief behind it is an error, never read as done" {
  brief p2-required waits "Waits." "[built-long-ago]" "[aidk-plans]" "[]"
  run organizer check
  [ "$status" -eq 1 ]
  expected="$(problem_after_missing_note waits built-long-ago)"
  [ "$output" = "$expected" ]
}

@test "an after entry that is no name is refused" {
  brief p2-required waits "Waits." "[../escape, Upper]" "[aidk-plans]" "[]"
  run organizer check
  [ "$status" -eq 1 ]
  expected="$(problem_bad_after_name_note waits ../escape)"
  expected+=$'\n'"$(problem_bad_after_name_note waits Upper)"
  [ "$output" = "$expected" ]
}

@test "every brief on a cycle is reported, and one leading into it is not" {
  brief p2-required a "A." "[c]" "[aidk-plans]" "[]"
  brief p2-required b "B." "[a]" "[aidk-plans]" "[]"
  brief p2-required c "C." "[b]" "[aidk-plans]" "[]"
  brief p2-required d "D." "[a]" "[aidk-plans]" "[]"
  brief p2-required self "Self." "[self]" "[aidk-plans]" "[]"
  run organizer check
  [ "$status" -eq 1 ]
  expected="$(problem_cycle_note a)"
  expected+=$'\n'"$(problem_cycle_note b)"
  expected+=$'\n'"$(problem_cycle_note c)"
  expected+=$'\n'"$(problem_cycle_note self)"
  [ "$output" = "$expected" ]
}

@test "a touches path that does not exist is named" {
  brief p2-required edits "Edits." "[]" "[aidk-plans, monoframe/mf-gone]" "[]"
  run organizer check
  [ "$status" -eq 1 ]
  expected="$(problem_touches_missing_note edits monoframe/mf-gone)"
  [ "$output" = "$expected" ]
}

@test "a creates path may be missing, but its folder may not" {
  brief p2-required makes "Makes." "[]" "[]" "[monoframe/mf-new, nowhere/mf-new]"
  run organizer check
  [ "$status" -eq 1 ]
  expected="$(problem_creates_folder_missing_note makes nowhere/mf-new)"
  [ "$output" = "$expected" ]
}

@test "an absolute path or one with a .. segment leaves the root and is never looked at" {
  brief p2-required out "Out." "[]" "[/etc, aidk-plans/../.., ..]" "[../sibling, a/../b]"
  run organizer check
  [ "$status" -eq 1 ]
  expected="$(problem_path_outside_note out touches /etc)"
  expected+=$'\n'"$(problem_path_outside_note out touches aidk-plans/../..)"
  expected+=$'\n'"$(problem_path_outside_note out touches ..)"
  expected+=$'\n'"$(problem_path_outside_note out creates ../sibling)"
  expected+=$'\n'"$(problem_path_outside_note out creates a/../b)"
  [ "$output" = "$expected" ]
}

@test "a file whose name is no brief name is reported" {
  brief p2-required Bad_Name "Bad." "[]" "[aidk-plans]" "[]"
  run organizer check
  [ "$status" -eq 1 ]
  expected="$(problem_bad_name_note Bad_Name)"
  [ "$output" = "$expected" ]
}

@test "a README in the briefs folder is never a brief" {
  printf '# About the briefs\n' >"$plans/README.md"
  run organizer check
  [ "$status" -eq 0 ]
}

@test "a mark naming a brief that is gone is a problem of the marks" {
  brief p2-required here "Here." "[]" "[aidk-plans]" "[]"
  mark gone s1 "$now"
  run organizer check
  [ "$status" -eq 1 ]
  expected="$(problem_mark_orphan_note gone)"
  [ "$output" = "$expected" ]
}

@test "a draft is checked for its summary alone" {
  draft p3-conditional bare-item "Bare."
  printf -- '---\nsummary: Loose.\ndraft: true\nafter: [nowhere, loose-item]\ntouches: [/etc, no-such-folder]\n---\n' >"$plans/p3-conditional/loose-item.md"
  run organizer check
  [ "$status" -eq 0 ]
  [ -z "$output" ]
  printf -- '---\ndraft: true\n---\n# Untitled\n' >"$plans/p4-optional/no-summary.md"
  run organizer check
  [ "$status" -eq 1 ]
  expected="$(problem_missing_field_note no-summary summary)"
  [ "$output" = "$expected" ]
}

# regression: a draft line saying anything but true made the file an ordinary
# brief without a word, offered as ready where its header passed.
@test "a draft may lie in any level" {
  draft p1-critical urgent-item "Urgent."
  draft p2-required soon-item "Soon."
  draft p4-optional someday "Someday."
  run organizer check
  [ "$status" -eq 0 ]
  [ -z "$output" ]
}

@test "a draft line saying anything but true is a problem, and the file is never offered" {
  printf -- '---\nsummary: Unsure.\ndraft: yes\nafter: []\ntouches: [aidk-plans]\ncreates: []\n---\n' >"$plans/p2-required/unsure.md"
  printf -- '---\nsummary: Bare.\ndraft: false\n---\n' >"$plans/p4-optional/bare-item.md"
  run organizer check
  [ "$status" -eq 1 ]
  expected="$(problem_bad_draft_value_note bare-item false)"
  expected+=$'\n'"$(problem_bad_draft_value_note unsure yes)"
  [ "$output" = "$expected" ]
  run organizer list
  [ "$status" -eq 1 ]
  unwanted="$(list_ready_line unsure p2-required "Unsure.")"
  [[ "$output" != *"$unwanted"* ]]
}

@test "a folder that is no level is a problem, and nothing in it is read" {
  brief p2-required kept "Kept." "[]" "[aidk-plans]" "[]"
  mkdir -p "$plans/p2-requried"
  printf '# No header at all\n' >"$plans/p2-requried/lost.md"
  run organizer check
  [ "$status" -eq 1 ]
  expected="$(problem_unknown_level_folder_note p2-requried "p1-critical, p2-required, p3-conditional, p4-optional, p5-delayed")"
  [ "$output" = "$expected" ]
}

@test "a file lying directly in the briefs folder is in no level, and still checked" {
  printf -- '---\nsummary: Flat.\nafter: [nowhere]\ntouches: [aidk-plans]\ncreates: []\n---\n' >"$plans/flat.md"
  run organizer check
  [ "$status" -eq 1 ]
  expected="$(problem_in_no_level_note flat)"
  expected+=$'\n'"$(problem_after_missing_note flat nowhere)"
  [ "$output" = "$expected" ]
}

@test "one name in two levels is a problem naming both" {
  brief p1-critical twice "Once." "[]" "[aidk-plans]" "[]"
  draft p4-optional twice "Twice."
  brief p2-required single "Single." "[]" "[aidk-plans]" "[]"
  run organizer check
  [ "$status" -eq 1 ]
  expected="$(problem_name_in_levels_note twice "p1-critical, p4-optional")"
  [ "$output" = "$expected" ]
}

@test "a written-by is judged as a session id where present, and may be missing" {
  brief p2-required by-one "By one." "[]" "[aidk-plans]" "[]" session-1
  draft p4-optional item-by-one "By one." session-1
  brief p2-required unsigned "Unsigned." "[]" "[aidk-plans]" "[]"
  run organizer check
  [ "$status" -eq 0 ]
  [ -z "$output" ]
  brief p2-required bad-writer "Bad." "[]" "[aidk-plans]" "[]" "two words"
  draft p4-optional bad-item "Bad." "../x"
  run organizer check
  [ "$status" -eq 1 ]
  expected="$(problem_bad_writer_note bad-item ../x)"
  expected+=$'\n'"$(problem_bad_writer_note bad-writer "two words")"
  [ "$output" = "$expected" ]
}

# regression: a failed part of the check went unseen; a cycle passed as clean.
@test "a part of the check that fails refuses the check, never passes the folder" {
  brief p2-required a "A." "[b]" "[aidk-plans]" "[]"
  brief p2-required b "B." "[a]" "[aidk-plans]" "[]"
  # An awk that fails where it splits its input on a separator, as the cycle
  # search does; the header reader's and the marks reader's awk still run.
  real_awk="$(command -v awk)"
  # shellcheck disable=SC2016 # The fake's own bash expands these, not the test.
  printf '#!/usr/bin/env bash\n[ "$1" != -F ] || exit 2\nexec %q "$@"\n' "$real_awk" >"$fakebin/awk"
  chmod +x "$fakebin/awk"
  for command in check list; do
    run --separate-stderr organizer "$command"
    [ "$status" -eq 1 ]
    [ -z "$output" ]
    expected="$(refuse_check_unfinished_note)"
    [ "$stderr" = "$expected" ]
  done
}
