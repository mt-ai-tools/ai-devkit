# shellcheck disable=SC2154 # The throwaway project's variables are set by the setup the suite loads.
# shellcheck disable=SC1010 # done is the organizer's subcommand here, never a loop's end.
bats_require_minimum_version 1.5.0

# Behavior tests for a marks folder that can be listed but not written: every
# operation that would write it refuses before changing anything, in the
# organizer's own words. Let through, taking and freeing failed with the
# shell's own error, and finishing deleted the brief and rewrote its waiters
# before failing on the mark, leaving a mark that names a brief now gone.

load project

setup() {
  setup_project
  place aidk-plans
  brief p2-required file-trash "Trash." "[]" "[aidk-plans]" "[]"
  brief p2-required frozen-account "Frozen." "[]" "[aidk-plans]" "[]"
  brief p2-required waits "Waits." "[file-trash]" "[aidk-plans]" "[]"
  brief p2-required also-waits "Also." "[frozen-account, file-trash]" "[aidk-plans]" "[]"
  mark file-trash session-1 "$now"
  chmod 555 "$marks"
}

# The folders are opened up again whatever a test did, so the run's temporary
# folder can always be cleared.
teardown() {
  [ ! -d "$project/aidk-organizer" ] || chmod u+rwx "$project/aidk-organizer"
  [ ! -d "$marks" ] || chmod u+rwx "$marks"
}

# Every entry of the marks folder, hidden ones too, one per line.
list_marks() {
  ls -A "$marks"
}

@test "taking is refused with the reason, and no mark or hidden copy is left" {
  run --separate-stderr organizer take frozen-account session-2
  [ "$status" -eq 1 ]
  expected="$(refuse_marks_unwritable_note "$marks")"
  [ "$stderr" = "$expected" ]
  entries="$(list_marks)"
  [ "$entries" = "file-trash" ]
}

@test "freeing a session is refused with the reason, and its mark stays" {
  run --separate-stderr organizer free session-1
  [ "$status" -eq 1 ]
  expected="$(refuse_marks_unwritable_note "$marks")"
  [ "$stderr" = "$expected" ]
  [ -f "$marks/file-trash" ]
}

@test "freeing a brief is refused with the reason, and its mark stays" {
  run --separate-stderr organizer free-brief file-trash
  [ "$status" -eq 1 ]
  expected="$(refuse_marks_unwritable_note "$marks")"
  [ "$stderr" = "$expected" ]
  [ -f "$marks/file-trash" ]
}

@test "finishing is refused before the brief or any waiter changes" {
  cp -p "$plans/p2-required/file-trash.md" "$plans/p2-required/waits.md" "$plans/p2-required/also-waits.md" "$BATS_TEST_TMPDIR/"
  run --separate-stderr organizer done file-trash
  [ "$status" -eq 1 ]
  [ -z "$output" ]
  expected="$(refuse_marks_unwritable_note "$marks")"
  [ "$stderr" = "$expected" ]
  cmp "$plans/p2-required/file-trash.md" "$BATS_TEST_TMPDIR/file-trash.md"
  cmp "$plans/p2-required/waits.md" "$BATS_TEST_TMPDIR/waits.md"
  cmp "$plans/p2-required/also-waits.md" "$BATS_TEST_TMPDIR/also-waits.md"
  entries="$(ls -A "$plans/p2-required")"
  expected="$(printf 'also-waits.md\nfile-trash.md\nfrozen-account.md\nwaits.md')"
  [ "$entries" = "$expected" ]
  [ -f "$marks/file-trash" ]
}

# regression: the folder turning read-only between the up-front check and the
# mark's removal must still leave nothing half-finished. An `rm` of the
# suite's own, first on the organizer's path, closes the folder just before it
# removes anything there, which is that moment.
@test "a folder closed after the check still leaves the brief and its waiters as they were" {
  chmod u+rwx "$marks"
  # shellcheck disable=SC2016 # The fake's own bash expands these, not the test.
  printf '#!/usr/bin/env bash\nfor a in "$@"; do case "$a" in %s/*) chmod 555 %s ;; esac; done\nexec /bin/rm "$@"\n' \
    "$marks" "$marks" >"$fakebin/rm"
  chmod +x "$fakebin/rm"
  cp -p "$plans/p2-required/file-trash.md" "$plans/p2-required/waits.md" "$plans/p2-required/also-waits.md" "$BATS_TEST_TMPDIR/"
  run --separate-stderr organizer done file-trash
  [ "$status" -eq 1 ]
  [ -z "$output" ]
  expected="$(refuse_marks_unwritable_note "$marks")"
  [ "$stderr" = "$expected" ]
  cmp "$plans/p2-required/file-trash.md" "$BATS_TEST_TMPDIR/file-trash.md"
  cmp "$plans/p2-required/waits.md" "$BATS_TEST_TMPDIR/waits.md"
  cmp "$plans/p2-required/also-waits.md" "$BATS_TEST_TMPDIR/also-waits.md"
  entries="$(ls -A "$plans/p2-required")"
  expected="$(printf 'also-waits.md\nfile-trash.md\nfrozen-account.md\nwaits.md')"
  [ "$entries" = "$expected" ]
  [ -f "$marks/file-trash" ]
}

@test "a missing folder is created by taking, and refused in the organizer's words where it cannot be" {
  chmod u+rwx "$marks"
  rm -r "$marks"
  run organizer take frozen-account session-2
  [ "$status" -eq 0 ]
  [ -f "$marks/frozen-account" ]
  rm -r "$marks"
  chmod 555 "$project/aidk-organizer"
  run --separate-stderr organizer take frozen-account session-2
  [ "$status" -eq 1 ]
  expected="$(refuse_marks_unwritable_note "$marks")"
  [ "$stderr" = "$expected" ]
  [ ! -e "$marks" ]
}

@test "a missing folder leaves freeing and finishing nothing to remove" {
  chmod u+rwx "$marks"
  rm -r "$marks"
  run organizer free session-1
  [ "$status" -eq 0 ]
  run organizer free-brief file-trash
  [ "$status" -eq 0 ]
  run organizer done file-trash
  [ "$status" -eq 0 ]
  [ ! -e "$plans/p2-required/file-trash.md" ]
}

@test "the session-end hook says the refusal and lets the session end" {
  run --separate-stderr bash -c "printf '%s' '{\"session_id\":\"session-1\"}' | '$BATS_TEST_DIRNAME/../hooks/end-hook.sh'"
  [ "$status" -eq 0 ]
  expected="$(refuse_marks_unwritable_note "$marks")"
  expected+=$'\n'"$(end_not_freed_note session-1)"
  [ "$stderr" = "$expected" ]
  [ -f "$marks/file-trash" ]
}

# An `ln` of the suite's own, first on the organizer's path, that closes the
# marks folder once the hidden copy is written and then fails the link, or
# makes it first: the hidden copy can then no longer be removed.
closing_ln() {
  printf '#!/usr/bin/env bash\n%s\nchmod 555 %s\nexit %s\n' "$1" "$marks" "$2" >"$fakebin/ln"
  chmod +x "$fakebin/ln"
}

# regression: a hidden copy left behind when the folder closed mid-take was
# reported only by rm's own message, or not at all.
@test "a failed take whose hidden copy cannot be removed says so, naming it" {
  chmod u+rwx "$marks"
  closing_ln ":" 1
  run --separate-stderr organizer take frozen-account session-2
  [ "$status" -eq 1 ]
  copy="$(ls -d "$marks"/.frozen-account.*)"
  expected="$(refuse_mark_not_placed_note frozen-account)"
  expected+=$'\n'"$(refuse_hidden_copy_left_note "$copy")"
  [ "$stderr" = "$expected" ]
  [ ! -e "$marks/frozen-account" ]
}

@test "a take whose hidden copy cannot be removed still takes, and says so" {
  chmod u+rwx "$marks"
  closing_ln '/bin/ln "$@" || exit 1' 0
  run --separate-stderr organizer take frozen-account session-2
  [ "$status" -eq 0 ]
  copy="$(ls -d "$marks"/.frozen-account.*)"
  expected="$(refuse_hidden_copy_left_note "$copy")"
  [ "$stderr" = "$expected" ]
  content="$(cat "$marks/frozen-account")"
  [ "$content" = $'session: session-2\nsince: 2026-10-04T21:30:00Z' ]
}
