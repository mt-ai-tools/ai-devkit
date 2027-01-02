bats_require_minimum_version 1.5.0

# Behavior tests for the working copies' place: laid under the project and
# under a copy, following the organizer's working folder where the project
# sets it, and refused where that folder lies outside the project.
#
# The reader is loaded from a copy of the kit's readers laid as a plain folder
# into a throwaway git project, so the project is the one around the laid
# copy. The tests run from a folder that is not the project root.

setup() {
  # Git reads no config but the suite's own: a home of its own for the
  # inherited global level, and no system level.
  export HOME="$BATS_TEST_TMPDIR/home"
  export GIT_CONFIG_NOSYSTEM=1
  export GIT_AUTHOR_NAME=suite GIT_AUTHOR_EMAIL=suite@example.invalid
  export GIT_COMMITTER_NAME=suite GIT_COMMITTER_EMAIL=suite@example.invalid
  top="$(cd "$BATS_TEST_TMPDIR" && pwd -P)"
  mkdir -p "$HOME" "$top/elsewhere"
  project="$top/project"
  git init --quiet -b main "$project"
  git -C "$project" commit --quiet --allow-empty -m "first"
  mkdir -p "$project/tools/kit/lib"
  cp -R "$BATS_TEST_DIRNAME/../readers" "$project/tools/kit/lib/readers"
  # shellcheck source=../readers/working-copies.sh
  . "$project/tools/kit/lib/readers/working-copies.sh"
  cd "$top/elsewhere" || return
}

@test "with every setting empty, the place lies in the organizer's working folder of the folder given" {
  run --separate-stderr find_working_copies_place "$project" s1
  [ "$status" -eq 0 ]
  [ "$output" = "$project/aidk-organizer/working-copies/s1" ]
  run --separate-stderr find_working_copies_place "$top/copies/session/s1" s1
  [ "$status" -eq 0 ]
  [ "$output" = "$top/copies/session/s1/aidk-organizer/working-copies/s1" ]
  run to_working_copy_path "$output" aidk-plans/p1/brief.md
  [ "$output" = "$top/copies/session/s1/aidk-organizer/working-copies/s1/aidk-plans/p1/brief.md" ]
}

@test "an organizer's working folder set elsewhere inside the project moves the place with it" {
  mkdir -p "$project/work/organizer"
  printf 'AIDK_ORGANIZER=work/organizer\n' >"$project/aidk-config.env"
  run --separate-stderr find_working_copies_place "$top/copies/session/s1" s1
  [ "$status" -eq 0 ]
  [ "$output" = "$top/copies/session/s1/work/organizer/working-copies/s1" ]
}

@test "an organizer's working folder set outside the project is refused" {
  mkdir -p "$top/outside"
  printf 'AIDK_ORGANIZER=../outside\n' >"$project/aidk-config.env"
  note="$(working_copies_outside_note "$project/../outside" "$project")"
  run --separate-stderr find_working_copies_place "$project" s1
  [ "$status" -eq 1 ]
  [ -z "$output" ]
  [ "$stderr" = "$note" ]
}
