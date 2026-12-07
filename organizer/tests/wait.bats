# shellcheck disable=SC2154 # The throwaway project's variables are set by the setup the suite loads.
# shellcheck disable=SC1010 # done is the organizer's subcommand here, never a loop's end.
bats_require_minimum_version 1.5.0

# Behavior tests for a brief's wait: written into its after list with every
# other byte kept and the path printed, read back one a line, ended by
# finishing the brief waited for; refused, changing nothing, for a brief that
# is unknown, itself, or one that waits back; and read back never as over
# where a name in the list is no brief.

load project

setup() {
  setup_project
  place aidk-plans
  brief p2-required file-trash "Trash." "[]" "[aidk-plans]" "[]"
  brief p2-required media-bucket "Bucket." "[]" "[aidk-plans]" "[]"
  brief p2-required one-reporter "Reporter." "[media-bucket]" "[aidk-plans]" "[]"
}

@test "wait writes the brief waited on into the after list, prints the path, and waits reads it back" {
  run --separate-stderr organizer wait file-trash media-bucket
  [ "$status" -eq 0 ]
  [ "$output" = "$plans/p2-required/file-trash.md" ]
  content="$(cat "$plans/p2-required/file-trash.md")"
  expected="$(printf -- '---\nsummary: Trash.\nafter: [media-bucket]\ntouches: [aidk-plans]\ncreates: []\n---\n\n# file-trash\n\nBody.')"
  [ "$content" = "$expected" ]
  run organizer wait file-trash one-reporter
  [ "$status" -eq 0 ]
  grep -qxF -- "after: [media-bucket, one-reporter]" "$plans/p2-required/file-trash.md"
  run --separate-stderr organizer waits file-trash
  [ "$status" -eq 0 ]
  [ "$output" = $'media-bucket\none-reporter' ]
  run organizer list
  expected="$(list_waiting_line file-trash p2-required "media-bucket, one-reporter")"
  [[ "$output" == *"$expected"* ]]
}

@test "a wait already written changes nothing and prints nothing" {
  run organizer wait one-reporter media-bucket
  [ "$status" -eq 0 ]
  [ -z "$output" ]
  grep -qxF -- "after: [media-bucket]" "$plans/p2-required/one-reporter.md"
}

@test "a brief waiting on nothing reads back as nothing" {
  run --separate-stderr organizer waits file-trash
  [ "$status" -eq 0 ]
  [ -z "$output" ]
}

@test "finishing the brief waited for ends the wait: waits reads nothing" {
  run organizer wait file-trash media-bucket
  run organizer done media-bucket
  [ "$status" -eq 0 ]
  run organizer waits file-trash
  [ "$status" -eq 0 ]
  [ -z "$output" ]
}

@test "a taken brief may be written a wait: it stays taken" {
  mark file-trash session-1 "$now"
  run organizer wait file-trash media-bucket
  [ "$status" -eq 0 ]
  run organizer list
  expected="$(list_taken_line file-trash p2-required "0 min" session-)"
  [[ "$output" == *"$expected"* ]]
}

@test "an unknown brief, a name that is no name, a brief waiting on itself, or one waiting back is refused, and nothing changes" {
  cp -r "$plans" "$BATS_TEST_TMPDIR/plans-before"
  run --separate-stderr organizer wait file-trash no-such-brief
  [ "$status" -eq 1 ]
  expected="$(refuse_no_brief_note no-such-brief)"
  [ "$stderr" = "$expected" ]
  run --separate-stderr organizer wait ../x media-bucket
  [ "$status" -eq 1 ]
  expected="$(refuse_bad_name_note ../x)"
  [ "$stderr" = "$expected" ]
  run --separate-stderr organizer wait file-trash file-trash
  [ "$status" -eq 1 ]
  expected="$(refuse_wait_self_note file-trash)"
  [ "$stderr" = "$expected" ]
  run --separate-stderr organizer wait media-bucket one-reporter
  [ "$status" -eq 1 ]
  [ -z "$output" ]
  expected="$(refuse_wait_cycle_note media-bucket one-reporter)"
  [ "$stderr" = "$expected" ]
  diff -r "$plans" "$BATS_TEST_TMPDIR/plans-before"
}

@test "a wait closing a longer cycle is refused too" {
  brief p2-required far-end "Far." "[one-reporter]" "[aidk-plans]" "[]"
  run --separate-stderr organizer wait media-bucket far-end
  [ "$status" -eq 1 ]
  expected="$(refuse_wait_cycle_note media-bucket far-end)"
  [ "$stderr" = "$expected" ]
}

@test "an after list that cannot be read, or a folder that cannot be written, is refused, and nothing changes" {
  printf -- '---\nsummary: Broken.\nafter: media-bucket\ntouches: [aidk-plans]\ncreates: []\n---\n' >"$plans/p2-required/broken.md"
  run --separate-stderr organizer wait broken file-trash
  [ "$status" -eq 1 ]
  expected="$(refuse_header_unreadable_note broken)"
  [ "$stderr" = "$expected" ]
  run --separate-stderr organizer waits broken
  [ "$status" -eq 1 ]
  [ -z "$output" ]
  expected="$(refuse_header_unreadable_note broken)"
  [ "$stderr" = "$expected" ]
  cp "$plans/p2-required/file-trash.md" "$BATS_TEST_TMPDIR/file-trash-before"
  chmod a-w "$plans/p2-required"
  run --separate-stderr organizer wait file-trash media-bucket
  chmod u+w "$plans/p2-required"
  [ "$status" -eq 1 ]
  expected="$(refuse_wait_unwritten_note file-trash)"
  [ "$stderr" = "$expected" ]
  cmp "$plans/p2-required/file-trash.md" "$BATS_TEST_TMPDIR/file-trash-before"
  hidden="$(find "$plans" -name '.*' -type f)"
  [ -z "$hidden" ]
}

@test "a brief whose file cannot be read is refused by wait and by waits, and nothing changes" {
  cp "$plans/p2-required/one-reporter.md" "$BATS_TEST_TMPDIR/one-reporter-before"
  chmod 000 "$plans/p2-required/one-reporter.md"
  run --separate-stderr organizer wait one-reporter file-trash
  local wait_status="$status" wait_output="$output" wait_stderr="$stderr"
  run --separate-stderr organizer waits one-reporter
  chmod u+rw "$plans/p2-required/one-reporter.md"
  [ "$wait_status" -eq 1 ]
  [ -z "$wait_output" ]
  expected="$(refuse_header_unreadable_note one-reporter)"
  [[ "$wait_stderr" == *"$expected" ]]
  cmp "$plans/p2-required/one-reporter.md" "$BATS_TEST_TMPDIR/one-reporter-before"
  hidden="$(find "$plans" -name '.*' -type f)"
  [ -z "$hidden" ]
  [ "$status" -eq 1 ]
  [ -z "$output" ]
  expected="$(refuse_header_unreadable_note one-reporter)"
  [[ "$stderr" == *"$expected" ]]
}

@test "waits never reads a name that is no brief as over: it is refused" {
  brief p2-required stranded "Stranded." "[gone-brief]" "[aidk-plans]" "[]"
  run --separate-stderr organizer waits stranded
  [ "$status" -eq 1 ]
  [ -z "$output" ]
  expected="$(refuse_awaited_missing_note stranded gone-brief)"
  [ "$stderr" = "$expected" ]
  run --separate-stderr organizer waits no-such-brief
  [ "$status" -eq 1 ]
  expected="$(refuse_no_brief_note no-such-brief)"
  [ "$stderr" = "$expected" ]
}

@test "a wait is written and read across levels, where the brief lies" {
  brief p1-critical urgent "Urgent." "[]" "[aidk-plans]" "[]"
  brief p4-optional later "Later." "[]" "[aidk-plans]" "[]"
  run --separate-stderr organizer wait later urgent
  [ "$status" -eq 0 ]
  [ "$output" = "$plans/p4-optional/later.md" ]
  grep -qxF -- "after: [urgent]" "$plans/p4-optional/later.md"
  run --separate-stderr organizer waits later
  [ "$status" -eq 0 ]
  [ "$output" = "urgent" ]
  hidden="$(find "$plans" -name '.*' -type f)"
  [ -z "$hidden" ]
}

@test "waits never reads a brief in no level, or in two, as one that can finish: it is refused" {
  brief p2-required stranded "Stranded." "[flat, twice]" "[aidk-plans]" "[]"
  printf -- '---\nsummary: Flat.\nafter: []\ntouches: [aidk-plans]\ncreates: []\n---\n' >"$plans/flat.md"
  run --separate-stderr organizer waits stranded
  [ "$status" -eq 1 ]
  expected="$(refuse_awaited_missing_note stranded flat)"
  [ "$stderr" = "$expected" ]
  brief p2-required flat "Flat." "[]" "[aidk-plans]" "[]"
  brief p1-critical twice "Once." "[]" "[aidk-plans]" "[]"
  brief p3-conditional twice "Twice." "[]" "[aidk-plans]" "[]"
  run --separate-stderr organizer waits stranded
  [ "$status" -eq 1 ]
  expected="$(refuse_awaited_missing_note stranded twice)"
  [ "$stderr" = "$expected" ]
}

# regression: a cycle search read inside an argument read as none on failure.
@test "a cycle search that fails refuses the wait, and nothing changes" {
  cp -r "$plans" "$BATS_TEST_TMPDIR/plans-before"
  # An awk that fails where it splits its input on a separator, as the cycle
  # search does; the header reader's awk still runs.
  real_awk="$(command -v awk)"
  # shellcheck disable=SC2016 # The fake's own bash expands these, not the test.
  printf '#!/usr/bin/env bash\n[ "$1" != -F ] || exit 2\nexec %q "$@"\n' "$real_awk" >"$fakebin/awk"
  chmod +x "$fakebin/awk"
  run --separate-stderr organizer wait media-bucket one-reporter
  [ "$status" -eq 1 ]
  [ -z "$output" ]
  expected="$(refuse_wait_cycle_unknown_note media-bucket one-reporter)"
  [ "$stderr" = "$expected" ]
  diff -r "$plans" "$BATS_TEST_TMPDIR/plans-before"
}
