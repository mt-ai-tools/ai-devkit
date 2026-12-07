# shellcheck disable=SC2154 # The throwaway project's variables are set by the setup the suite loads.
# shellcheck disable=SC1010 # done is the organizer's subcommand here, never a loop's end.
# shellcheck disable=SC2031 # Each test runs apart; a sourced library's own plans is never the test's.
bats_require_minimum_version 1.5.0

# Behavior tests for a briefs folder that exists but cannot be listed: every
# operation is refused with the reason before it runs. Read as empty, it would
# show nothing to do and let a finish free no waiter. Past the entry, each
# operation refuses it again on its own: a folder that stops being listable
# after the entry looked, here one whose files can still be reached by name,
# never reads as holding no briefs.

load project

setup() {
  setup_project
  place aidk-plans
  brief p2-required file-trash "Trash." "[]" "[aidk-plans]" "[]"
  brief p2-required waits "Waits." "[file-trash]" "[aidk-plans]" "[]"
  . "$BATS_TEST_DIRNAME/../../lib/readers/collection.sh"
  chmod 000 "$plans"
}

# The folder is opened up again whatever a test did, so the run's temporary
# folder can always be cleared.
teardown() {
  chmod u+rwx "$plans"
}

@test "the list is refused with the reason, and shows nothing as ready" {
  run --separate-stderr organizer list
  [ "$status" -eq 1 ]
  [ -z "$output" ]
  expected="$(collection_unreadable_note "$plans")"
  [ "$stderr" = "$expected" ]
}

@test "taking is refused with the folder's reason, not as an unknown brief" {
  run --separate-stderr organizer take file-trash session-1
  [ "$status" -eq 1 ]
  expected="$(collection_unreadable_note "$plans")"
  [ "$stderr" = "$expected" ]
}

@test "finishing is refused before anything changes" {
  run --separate-stderr organizer done file-trash
  [ "$status" -eq 1 ]
  expected="$(collection_unreadable_note "$plans")"
  [ "$stderr" = "$expected" ]
  chmod u+rwx "$plans"
  [ -f "$plans/p2-required/file-trash.md" ]
}

@test "the brief rows are refused on their own, never listed as none" {
  . "$BATS_TEST_DIRNAME/../lib/briefs.sh"
  run --separate-stderr list_brief_rows "$plans"
  [ "$status" -eq 1 ]
  [ -z "$output" ]
  expected="$(collection_unreadable_note "$plans")"
  [ "$stderr" = "$expected" ]
}

# The organizer's operations, loaded as its entry loads them, for a folder
# whose files can be reached by name but which cannot be listed.
load_operations() {
  local lib="$BATS_TEST_DIRNAME/../lib" part
  for part in words clock briefs marks check list done taken wait; do
    # shellcheck disable=SC1090 # Each part is loaded by name in turn, as the entry loads them.
    . "$lib/$part.sh"
  done
  chmod u=wx "$plans"
}

@test "past the entry, the list and the check are refused rather than shown empty" {
  load_operations
  run --separate-stderr list_briefs "$plans" "$project" "$marks" "$now"
  [ "$status" -eq 1 ]
  [ -z "$output" ]
  expected="$(collection_unreadable_note "$plans")"
  [ "$stderr" = "$expected" ]
  run --separate-stderr list_problem_lines "$plans" "$project" "$marks"
  [ "$status" -eq 1 ]
  [ -z "$output" ]
  expected="$(collection_unreadable_note "$plans")"
  [ "$stderr" = "$expected" ]
}

@test "past the entry, finishing is refused and the brief stays" {
  load_operations
  run --separate-stderr finish_brief "$plans" "$marks" file-trash
  [ "$status" -eq 1 ]
  [ -z "$output" ]
  expected="$(collection_unreadable_note "$plans")"
  [ "$stderr" = "$expected" ]
  [ -f "$plans/p2-required/file-trash.md" ]
}

@test "past the entry, a wait is refused and nothing is written" {
  chmod u+rwx "$plans"
  brief p2-required other "Other." "[]" "[aidk-plans]" "[]"
  load_operations
  run --separate-stderr write_wait "$plans" other file-trash
  [ "$status" -eq 1 ]
  [ -z "$output" ]
  expected="$(collection_unreadable_note "$plans")"
  [ "$stderr" = "$expected" ]
  grep -qx 'after: \[\]' "$plans/p2-required/other.md"
}

@test "past the entry, the taken briefs are refused rather than listed as none" {
  mark file-trash session-1 "$now"
  load_operations
  run --separate-stderr list_taken_briefs "$plans" "$marks"
  [ "$status" -eq 1 ]
  [ -z "$output" ]
  expected="$(collection_unreadable_note "$plans")"
  [ "$stderr" = "$expected" ]
}

@test "a level folder that cannot be listed refuses taking with its reason, not as an unknown brief" {
  chmod u+rwx "$plans"
  chmod 000 "$plans/p2-required"
  run --separate-stderr organizer take file-trash session-1
  chmod u+rwx "$plans/p2-required"
  [ "$status" -eq 1 ]
  expected="$(collection_unreadable_note "$plans/p2-required")"
  [ "$stderr" = "$expected" ]
  [ ! -e "$marks/file-trash" ]
}
