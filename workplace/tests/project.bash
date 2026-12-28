# A throwaway project for workplace's suites, with a copy of the kit laid
# into it. Loaded by the suites, never run alone.
#
# The suites run the laid copy, which serves only the project it lies in,
# never the one the suite is run from. They run from a folder that is not the
# project root, so a path read from the working directory instead of the root
# shows up as a failure. Git reads no config but the suite's own: a home of
# its own for the inherited global level, and no system level.
setup_project() {
  export HOME="$BATS_TEST_TMPDIR/home"
  export GIT_CONFIG_NOSYSTEM=1
  export GIT_AUTHOR_NAME=suite GIT_AUTHOR_EMAIL=suite@example.invalid
  export GIT_COMMITTER_NAME=suite GIT_COMMITTER_EMAIL=suite@example.invalid
  top="$(cd "$BATS_TEST_TMPDIR" && pwd -P)"
  project="$top/project"
  kit="$project/tools/kit"
  # shellcheck disable=SC2034 # Read by the suites that load this.
  config="$project/aidk-config.env"
  mkdir -p "$HOME" "$top/elsewhere"
  git init --quiet -b main "$project"
  git -C "$project" commit --quiet --allow-empty -m first
  lay_kit "$kit"
  cd "$top/elsewhere" || return
}

# The kit's parts that workplace and its commands stand on, copied into the
# folder given as the kit's root.
lay_kit() {
  local part
  mkdir -p "$1"
  for part in lib organizer version-control workplace; do
    cp -R "$BATS_TEST_DIRNAME/../../$part" "$1/$part"
  done
}

# The kit as a repository of its own at the path given inside the project,
# committed there as a sub-repository.
mount_kit() {
  local path="$1"
  git init --quiet -b main "$project/$path"
  lay_kit "$project/$path"
  git -C "$project/$path" add --all
  git -C "$project/$path" commit --quiet -m kit
  # git warns of a repository added inside another, which is what a pin is.
  git -C "$project" add "$path" 2>/dev/null
  git -C "$project" commit --quiet -m "kit mounted"
}

# The list, as the laid kit at the folder given prints it in a shell of its
# own, from the caller's folder.
list_paths_of() {
  # shellcheck disable=SC2016 # The inner shell expands its own argument.
  run --separate-stderr bash -c '
    . "$1/lib/readers/config.sh"
    . "$1/workplace/lib/claude-files.sh"
    . "$1/workplace/lib/paths.sh"
    list_workplace_paths' _ "$1"
}
