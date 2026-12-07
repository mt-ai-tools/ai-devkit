# shellcheck disable=SC2154 # The throwaway project's variables are set by the setup the suite loads.
# shellcheck disable=SC1010 # done is the organizer's subcommand here, never a loop's end.
bats_require_minimum_version 1.5.0

# Behavior tests for finishing a brief: the brief goes, its name leaves every
# waiter's after list with every other byte kept, its mark is freed, and every
# changed path is printed — or nothing changes at all. Each lies in a level of
# its own where it can, so every path is proved found where it lies.

load project

setup() {
  setup_project
  place aidk-plans
  brief p1-critical media-bucket "Bucket." "[]" "[aidk-plans]" "[]"
  brief p2-required one-reporter "Reporter." "[]" "[aidk-plans]" "[]"
  brief p3-conditional file-trash "Trash." "[media-bucket]" "[aidk-plans]" "[]"
  brief p2-required users-going "Going." "[one-reporter, media-bucket, mount-parts]" "[aidk-plans]" "[]"
  brief p4-optional mount-parts "Parts." "[]" "[aidk-plans]" "[]"
}

@test "done deletes the brief, frees its waiters and prints the changed paths" {
  mark media-bucket session-1 "$now"
  run organizer done media-bucket
  [ "$status" -eq 0 ]
  [ "$output" = "$plans/p1-critical/media-bucket.md"$'\n'"$plans/p3-conditional/file-trash.md"$'\n'"$plans/p2-required/users-going.md" ]
  [ ! -e "$plans/p1-critical/media-bucket.md" ]
  [ ! -e "$marks/media-bucket" ]
  run organizer list
  [ "$status" -eq 0 ]
  expected="$(list_ready_line file-trash p3-conditional "Trash.")"
  [[ "$output" == *"$expected"* ]]
  expected="$(list_waiting_line users-going p2-required "one-reporter, mount-parts")"
  [[ "$output" == *"$expected"* ]]
}

@test "only the after line changes; every other byte stays as it was" {
  printf -- '---\nsummary: Odd.\nafter:   [media-bucket,one-reporter ]\ntouches: [aidk-plans]\ncreates: []\n---\n\nbody  with  spaces\n\tafter: [media-bucket]\nno line ending' >"$plans/p2-required/odd.md"
  cp "$plans/p2-required/odd.md" "$BATS_TEST_TMPDIR/odd-before"
  run organizer done media-bucket
  [ "$status" -eq 0 ]
  printf -- '---\nsummary: Odd.\nafter: [one-reporter]\ntouches: [aidk-plans]\ncreates: []\n---\n\nbody  with  spaces\n\tafter: [media-bucket]\nno line ending' >"$BATS_TEST_TMPDIR/odd-expected"
  cmp "$plans/p2-required/odd.md" "$BATS_TEST_TMPDIR/odd-expected"
  content="$(cat "$plans/p2-required/one-reporter.md")"
  expected="$(printf -- '---\nsummary: Reporter.\nafter: []\ntouches: [aidk-plans]\ncreates: []\n---\n\n# one-reporter\n\nBody.')"
  [ "$content" = "$expected" ]
}

@test "the last name leaving an after list leaves it empty, and the brief ready" {
  run organizer done media-bucket
  [ "$status" -eq 0 ]
  run grep -x 'after: \[\]' "$plans/p3-conditional/file-trash.md"
  [ "$status" -eq 0 ]
}

@test "each finish prints only what it changed, and a brief nobody waits on goes alone" {
  run organizer done one-reporter
  [ "$status" -eq 0 ]
  [ "$output" = "$plans/p2-required/one-reporter.md"$'\n'"$plans/p2-required/users-going.md" ]
  run organizer done users-going
  [ "$status" -eq 0 ]
  [ "$output" = "$plans/p2-required/users-going.md" ]
  [ ! -e "$plans/p2-required/users-going.md" ]
}

@test "a waiter in no level is rewritten where it lies, and a draft is never a waiter" {
  printf -- '---\nsummary: Flat.\nafter: [media-bucket]\ntouches: [aidk-plans]\ncreates: []\n---\n' >"$plans/flat.md"
  printf -- '---\nsummary: Item.\ndraft: true\nafter: [media-bucket]\n---\n' >"$plans/p4-optional/item.md"
  draft p3-conditional bare-item "Bare."
  cp "$plans/p4-optional/item.md" "$BATS_TEST_TMPDIR/item-before"
  run organizer done media-bucket
  [ "$status" -eq 0 ]
  [ "$output" = "$plans/p1-critical/media-bucket.md"$'\n'"$plans/p3-conditional/file-trash.md"$'\n'"$plans/flat.md"$'\n'"$plans/p2-required/users-going.md" ]
  grep -qx 'after: \[\]' "$plans/flat.md"
  cmp "$plans/p4-optional/item.md" "$BATS_TEST_TMPDIR/item-before"
  hidden="$(find "$plans" -name '.*' -type f)"
  [ -z "$hidden" ]
}

@test "a missing brief or a name that is no name is refused, and nothing changes" {
  cp -r "$plans" "$BATS_TEST_TMPDIR/plans-before"
  run --separate-stderr organizer done no-such-brief
  [ "$status" -eq 1 ]
  expected="$(refuse_no_brief_note no-such-brief)"
  [ "$stderr" = "$expected" ]
  printf 'keep\n' >"$project/keep.md"
  run --separate-stderr organizer done ../keep
  [ "$status" -eq 1 ]
  expected="$(refuse_bad_name_note ../keep)"
  [ "$stderr" = "$expected" ]
  [ -e "$project/keep.md" ]
  diff -r "$plans" "$BATS_TEST_TMPDIR/plans-before"
}

@test "a waiter whose after list cannot be read refuses the finish before any change" {
  printf -- '---\nsummary: Broken.\nafter: media-bucket\ntouches: [aidk-plans]\ncreates: []\n---\n' >"$plans/p2-required/broken.md"
  cp -r "$plans" "$BATS_TEST_TMPDIR/plans-before"
  run --separate-stderr organizer done media-bucket
  [ "$status" -eq 1 ]
  [ -z "$output" ]
  expected="$(refuse_header_unreadable_note broken)"
  [ "$stderr" = "$expected" ]
  diff -r "$plans" "$BATS_TEST_TMPDIR/plans-before"
}

# The listing reads every brief before a waiter is rewritten, and refuses one
# whose file cannot be read, so a waiter's own read is reached only by a file
# that stops being readable after the listing. The listing here hands back the
# rows it read while the file still could be, and the waiter read later fails.
@test "a waiter whose file stops being readable after the listing refuses the finish, leaving no hidden copy" {
  # shellcheck source=../lib/done.sh
  . "$lib/done.sh"
  listed="$(list_brief_rows "$plans")"
  list_brief_rows() { printf '%s' "$listed"; }
  cp -r "$plans" "$BATS_TEST_TMPDIR/plans-before"
  chmod 000 "$plans/p2-required/users-going.md"
  run --separate-stderr finish_brief "$plans" "$marks" media-bucket
  chmod u+rw "$plans/p2-required/users-going.md"
  [ "$status" -eq 1 ]
  [ -z "$output" ]
  expected="$(refuse_header_unreadable_note users-going)"
  [[ "$stderr" == *"$expected" ]]
  diff -r "$plans" "$BATS_TEST_TMPDIR/plans-before"
}

# regression: an after list that stopped being a list was rewritten as empty.
@test "a waiter whose after list stops being one after the listing refuses the finish, and nothing changes" {
  # shellcheck source=../lib/done.sh
  . "$lib/done.sh"
  listed="$(list_brief_rows "$plans")"
  list_brief_rows() { printf '%s' "$listed"; }
  sed -i 's/^after: \[one-reporter, media-bucket, mount-parts\]$/after: [one-reporter, media-bucket, mount-parts/' "$plans/p2-required/users-going.md"
  grep -qxF 'after: [one-reporter, media-bucket, mount-parts' "$plans/p2-required/users-going.md"
  cp -r "$plans" "$BATS_TEST_TMPDIR/plans-before"
  run --separate-stderr finish_brief "$plans" "$marks" media-bucket
  [ "$status" -eq 1 ]
  [ -z "$output" ]
  expected="$(refuse_header_unreadable_note users-going)"
  [ "$stderr" = "$expected" ]
  diff -r "$plans" "$BATS_TEST_TMPDIR/plans-before"
}
