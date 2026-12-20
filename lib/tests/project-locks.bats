bats_require_minimum_version 1.5.0

# Behavior tests for where a project's own lock files lie: inside the
# project's git folder, never the kit's own, asked from outside the project.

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
  kit="$project/tools/kit"
  # shellcheck source=../readers/project-locks.sh
  . "$BATS_TEST_DIRNAME/../readers/project-locks.sh"
  cd "$top/elsewhere" || return
}

# The kit as a repository of its own holding the kit's shared library,
# mounted as a sub-repository in a project with one commit.
mount_kit() {
  git init --quiet -b main "$project"
  git -C "$project" commit --quiet --allow-empty -m "first"
  git init --quiet -b main "$kit"
  cp -R "$BATS_TEST_DIRNAME/.." "$kit/lib"
  git -C "$kit" add lib
  git -C "$kit" commit --quiet -m "kit"
  # git warns of a repository added inside another, which is what a pin is.
  git -C "$project" add tools/kit 2>/dev/null
  git -C "$project" commit --quiet -m "kit mounted"
}

@test "a project's own locks lie in the project's git folder, not the kit's" {
  mount_kit
  # shellcheck disable=SC2016 # The inner shell expands its own argument.
  run --separate-stderr bash -c '. "$1" && find_project_locks' _ "$kit/lib/readers/project-locks.sh"
  [ "$status" -eq 0 ]
  [ "$output" = "$project/.git/$PROJECT_LOCKS_FOLDER" ]
}
