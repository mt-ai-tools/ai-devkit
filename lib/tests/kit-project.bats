bats_require_minimum_version 1.5.0

# Behavior tests for where the kit lies: the kit's repository found by git
# from the kit's own place under each mounting, a kit with no repository
# around it refused, and neither the caller's folder nor an inherited GIT_DIR
# choosing another.
#
# Each test lays a copy of the kit's shared library into a throwaway git
# project and asks the laid copy, from a folder outside the project.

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
  cd "$top/elsewhere" || return
}

# The kit's shared library, copied into the folder given.
lay_kit() {
  mkdir -p "$1"
  cp -R "$BATS_TEST_DIRNAME/.." "$1/lib"
}

# A repository at the folder, with one commit.
repository_at() {
  git init --quiet -b main "$1"
  git -C "$1" commit --quiet --allow-empty -m "first"
}

# The repository at the path given, inside the repository given, committed
# there as a sub-repository.
mount_repository() {
  local into="$1" path="$2"
  # git warns of a repository added inside another, which is what a pin is.
  git -C "$into" add "$path" 2>/dev/null
  git -C "$into" commit --quiet -m "$path mounted"
}

# The kit as a repository of its own, mounted in the project.
mount_kit() {
  git init --quiet -b main "$kit"
  lay_kit "$kit"
  git -C "$kit" add lib
  git -C "$kit" commit --quiet -m "kit"
  mount_repository "$project" tools/kit
}

# The answer of the kit laid at the folder given, asked from the caller's
# folder, with any variables given after it set before it.
find_repository() {
  local laid="$1"
  shift
  # shellcheck disable=SC2016 # The inner shell expands its own argument.
  run --separate-stderr env "$@" bash -c '. "$1" && find_kit_repository' _ "$laid/lib/readers/kit-project.sh"
}

answers() {
  [ "$status" -eq 0 ]
  [ "$output" = "$1" ]
}

refused() {
  [ "$status" -eq 1 ]
  [ -z "$output" ]
}

@test "a kit mounted as a sub-repository answers the repository above it" {
  repository_at "$project"
  mount_kit
  find_repository "$kit"
  answers "$project"
}

@test "a kit kept as a plain folder answers the top of the repository around it" {
  repository_at "$project"
  lay_kit "$kit"
  find_repository "$kit"
  answers "$project"
}

@test "a kit kept as a plain folder in a project that is itself a sub-repository answers that project" {
  repository_at "$top/above"
  repository_at "$top/above/project"
  mount_repository "$top/above" project
  lay_kit "$top/above/project/tools/kit"
  find_repository "$top/above/project/tools/kit"
  answers "$top/above/project"
}

@test "a kit cloned loose, with no repository above it, is refused" {
  git init --quiet -b main "$kit"
  lay_kit "$kit"
  git -C "$kit" add lib
  git -C "$kit" commit --quiet -m "kit"
  find_repository "$kit"
  refused
}

@test "a kit in no repository at all is refused" {
  lay_kit "$kit"
  find_repository "$kit"
  refused
}

@test "asked from inside another repository, the kit's repository is answered and the caller's is not" {
  repository_at "$project"
  mount_kit
  repository_at "$top/other"
  cd "$top/other" || return
  find_repository "$kit"
  answers "$project"
}

# With GIT_DIR set, git takes the folder it runs in as the top of the working
# tree, which only a kit kept as a plain folder can tell from its own top.
@test "an inherited GIT_DIR naming another repository chooses nothing" {
  repository_at "$project"
  lay_kit "$kit"
  repository_at "$top/other"
  find_repository "$kit" GIT_DIR="$top/other/.git"
  answers "$project"
}
