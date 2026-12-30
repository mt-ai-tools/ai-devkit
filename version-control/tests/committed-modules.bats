bats_require_minimum_version 1.5.0

# Behavior tests for reading a pin: the commit a repository's commit pins at
# a path, at the commit given or else at the checked-out one, and nothing
# where that commit cannot be read or holds no pin at the path.
#
# Each test builds a throwaway repository of three commits: the path a plain
# folder, then pinned at one commit, then at another.

setup() {
  # Git reads no config but the suite's own: a home of its own for the
  # inherited global level, and no system level.
  export HOME="$BATS_TEST_TMPDIR/home"
  export GIT_CONFIG_NOSYSTEM=1
  export GIT_AUTHOR_NAME=suite GIT_AUTHOR_EMAIL=suite@example.invalid
  export GIT_COMMITTER_NAME=suite GIT_COMMITTER_EMAIL=suite@example.invalid
  mkdir -p "$HOME"
  part="$BATS_TEST_DIRNAME/.."
  . "$part/lib/committed-modules.sh"

  repo="$BATS_TEST_TMPDIR/repo"
  git init --quiet -b main "$repo"
  mkdir "$repo/mods"
  printf 'plain\n' >"$repo/mods/file"
  git -C "$repo" add mods
  git -C "$repo" commit --quiet -m "a plain folder"
  plain="$(git -C "$repo" rev-parse HEAD)"

  older_pin=1111111111111111111111111111111111111111
  newer_pin=2222222222222222222222222222222222222222
  git -C "$repo" rm -r --cached --quiet mods
  git -C "$repo" update-index --add --cacheinfo "160000,$older_pin,mods"
  git -C "$repo" commit --quiet -m "pinned once"
  older="$(git -C "$repo" rev-parse HEAD)"
  git -C "$repo" update-index --cacheinfo "160000,$newer_pin,mods"
  git -C "$repo" commit --quiet -m "pinned again"
}

@test "the older commit's pin is printed for the older commit, and the newer pin for no commit given" {
  run --separate-stderr read_pinned_commit "$repo" mods "$older"
  [ "$status" -eq 0 ]
  [ "$output" = "$older_pin" ]
  run --separate-stderr read_pinned_commit "$repo" mods
  [ "$status" -eq 0 ]
  [ "$output" = "$newer_pin" ]
}

@test "a commit the repository lacks gives status 1, printing nothing" {
  run --separate-stderr read_pinned_commit "$repo" mods 3333333333333333333333333333333333333333
  [ "$status" -eq 1 ]
  [ -z "$output" ]
}

@test "an empty commit given gives status 1, printing nothing, and is never read as the checked-out one" {
  run --separate-stderr read_pinned_commit "$repo" mods ""
  [ "$status" -eq 1 ]
  [ -z "$output" ]
}

@test "a path that was a plain folder at the commit given gives status 1, printing nothing" {
  run --separate-stderr read_pinned_commit "$repo" mods "$plain"
  [ "$status" -eq 1 ]
  [ -z "$output" ]
}
