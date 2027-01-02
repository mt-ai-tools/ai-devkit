bats_require_minimum_version 1.5.0

# Behavior tests for the ids a session goes by: every id of its copy's
# record, found by any of them, and the id given alone where only another
# project's copy or a clean copy holds it, or nothing does.

setup() {
  # shellcheck source=../readers/session-copies.sh
  . "$BATS_TEST_DIRNAME/../readers/session-copies.sh"
  top="$(cd "$BATS_TEST_TMPDIR" && pwd -P)"
  project="$top/project"
  pool="$top/copies"
  mkdir -p "$project" "$top/other" "$pool/session/s1" "$pool/session/o1" "$pool/clean/c1"
  to_copy_record_text "$project" "" "" s1 s1b >"$pool/session/s1.record"
  to_copy_record_text "$top/other" "" "" o1 o1b >"$pool/session/o1.record"
  to_copy_record_text "$project" "" "" c1 c1b >"$pool/clean/c1.record"
}

goes_by() {
  run list_session_ids "$project" "$pool" "$1"
  [ "$status" -eq 0 ]
  [ "$output" = "$2" ]
}

@test "a session goes by every id of its copy's record, found by its first id or a later one" {
  goes_by s1 $'s1\ns1b'
  goes_by s1b $'s1\ns1b'
}

@test "an id that no record of the project's session copies holds stands alone" {
  goes_by s9 s9
  goes_by o1b o1b
  goes_by c1b c1b
}
