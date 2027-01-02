bats_require_minimum_version 1.5.0

# Behavior tests for the folder a session works in: the project for a call
# from inside it, the session's copy for a call from inside that copy, and a
# refusal for every other folder, the ones a session's shell could write
# among them.

setup() {
  # shellcheck source=../readers/session-folder.sh
  . "$BATS_TEST_DIRNAME/../readers/session-folder.sh"
  export HOME="$BATS_TEST_TMPDIR/home"
  export GIT_CONFIG_NOSYSTEM=1
  top="$(cd "$BATS_TEST_TMPDIR" && pwd -P)"
  mkdir -p "$HOME"
  project="$top/project"
  pool="$top/copies"
  sessions="$pool/session"
  clean="$pool/clean"
  mkdir -p "$project/mods/one" "$sessions" "$clean" "$top/elsewhere"
  git init --quiet -b main "$project"
}

# A repository at the folder given, with a record beside it naming the
# project given and each holder after it.
copy_at() {
  local copy="$1" of="$2"
  shift 2
  git init --quiet -b main "$copy"
  to_copy_record_text "$of" "" "" "$@" >"$copy.record"
}

finds() {
  run --separate-stderr find_session_folder "$1" "$project" "$pool" s2
  [ "$status" -eq 0 ]
  [ "$output" = "$2" ]
}

refuses() {
  local note
  note="$(session_folder_refused_note "$1" s2)"
  run --separate-stderr find_session_folder "$1" "$project" "$pool" s2
  [ "$status" -eq 1 ]
  [ -z "$output" ]
  [ "$stderr" = "$note" ]
}

@test "a call from the project or from a folder inside it finds the project" {
  finds "$project" "$project"
  finds "$project/mods/one" "$project"
}

@test "a call from inside the session's copy finds the copy" {
  copy_at "$sessions/s1" "$project" s1 s2
  mkdir -p "$sessions/s1/mods/one"
  git init --quiet -b main "$sessions/s1/mods/sub"
  finds "$sessions/s1" "$sessions/s1"
  finds "$sessions/s1/mods/one" "$sessions/s1"
  finds "$sessions/s1/mods/sub" "$sessions/s1"
}

@test "a call from another project's copy, or from a copy whose record lacks the id, is refused" {
  mkdir -p "$top/other"
  copy_at "$sessions/s2" "$top/other" s2
  refuses "$sessions/s2"
  copy_at "$sessions/s3" "$project" s3
  refuses "$sessions/s3"
}

@test "a call from a clone in the session copies' folder with no record is refused" {
  git init --quiet -b main "$sessions/s2"
  refuses "$sessions/s2"
}

@test "a call from a clean copy, or from a clean copies' folder with a record written by hand, is refused" {
  copy_at "$clean/s2" "$project" s2
  refuses "$clean/s2"
  mkdir -p "$clean/by-hand"
  printf 'project %s\nholder s2\n' "$project" >"$clean/by-hand.record"
  refuses "$clean/by-hand"
}

@test "a call from a sub-repository with a record beside it, inside a copy whose record lacks the id, is refused" {
  copy_at "$sessions/s3" "$project" s3
  copy_at "$sessions/s3/mods/sub" "$project" s2
  refuses "$sessions/s3/mods/sub"
}

@test "a call from a folder outside the project and the pool is refused" {
  refuses "$top/elsewhere"
}
