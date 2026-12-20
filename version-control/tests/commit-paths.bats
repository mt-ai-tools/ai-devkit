bats_require_minimum_version 1.5.0

# Behavior tests for the commit of named paths: the paths given committed and
# nothing else, whatever else stands staged or changed; and each path or state
# it does not commit told by a status of its own, with nothing committed and
# the files as they were.
#
# Each test builds a throwaway repository with three committed files.

setup() {
  # Git reads no config but the suite's own: a home of its own for the
  # inherited global level, and no system level.
  export HOME="$BATS_TEST_TMPDIR/home"
  export GIT_CONFIG_NOSYSTEM=1
  export GIT_AUTHOR_NAME=suite GIT_AUTHOR_EMAIL=suite@example.invalid
  export GIT_COMMITTER_NAME=suite GIT_COMMITTER_EMAIL=suite@example.invalid
  mkdir -p "$HOME"
  part="$BATS_TEST_DIRNAME/.."
  . "$part/../lib/readers/git-variables.sh"
  . "$part/lib/repository.sh"
  . "$part/lib/committed-modules.sh"
  . "$part/lib/copy-left-out.sh"
  . "$part/lib/commit-paths.sh"

  repo="$BATS_TEST_TMPDIR/repo"
  git init --quiet -b main "$repo"
  mkdir "$repo/plans"
  for file in one two three; do
    printf '%s\n' "$file" >"$repo/plans/$file"
  done
  git -C "$repo" add .
  git -C "$repo" commit --quiet -m first
  first="$(git -C "$repo" rev-parse HEAD)"
}

# The paths the commit at HEAD changed, one per line, with git's letter for
# each change.
committed_changes() {
  git -C "$repo" diff-tree --no-commit-id --name-status -r HEAD
}

# The repository's state: its commit, what is staged, and what is changed.
repository_state() {
  git -C "$repo" rev-parse HEAD
  git -C "$repo" status --porcelain --untracked-files=all
  find "$repo/plans" -type f -exec cat {} +
}

@test "the one path given is committed; a second staged and a third changed stay as they were" {
  printf 'one, changed\n' >"$repo/plans/one"
  printf 'two, staged\n' >"$repo/plans/two"
  git -C "$repo" add plans/two
  printf 'three, changed\n' >"$repo/plans/three"

  run --separate-stderr commit_named_paths "$repo" "a message" plans/one
  [ "$status" -eq 0 ]
  head="$(git -C "$repo" rev-parse HEAD)"
  parent="$(git -C "$repo" rev-parse HEAD^)"
  subject="$(git -C "$repo" log -1 --format=%s)"
  changes="$(committed_changes)"
  committed="$(git -C "$repo" show HEAD:plans/one)"
  staged="$(git -C "$repo" diff --cached --name-only)"
  staged_text="$(git -C "$repo" show :plans/two)"
  changed="$(git -C "$repo" diff --name-only)"
  [ "$output" = "$head" ]
  [ "$parent" = "$first" ]
  [ "$subject" = "a message" ]
  [ "$changes" = $'M\tplans/one' ]
  [ "$committed" = "one, changed" ]
  [ "$staged" = "plans/two" ]
  [ "$staged_text" = "two, staged" ]
  [ "$changed" = "plans/three" ]
}

@test "a new file is committed" {
  printf 'four\n' >"$repo/plans/four"

  run --separate-stderr commit_named_paths "$repo" "a message" plans/four
  [ "$status" -eq 0 ]
  changes="$(committed_changes)"
  left="$(git -C "$repo" status --porcelain --untracked-files=all)"
  [ "$changes" = $'A\tplans/four' ]
  [ -z "$left" ]
}

@test "a removed file is committed" {
  rm "$repo/plans/two"

  run --separate-stderr commit_named_paths "$repo" "a message" plans/two
  [ "$status" -eq 0 ]
  changes="$(committed_changes)"
  left="$(git -C "$repo" status --porcelain --untracked-files=all)"
  [ "$changes" = $'D\tplans/two' ]
  [ -z "$left" ]
}

@test "a file moved to a new path is committed, by both its paths" {
  mkdir "$repo/done"
  mv "$repo/plans/three" "$repo/done/three"

  run --separate-stderr commit_named_paths "$repo" "a message" plans/three done/three
  [ "$status" -eq 0 ]
  changes="$(committed_changes)"
  left="$(git -C "$repo" status --porcelain --untracked-files=all)"
  [ "$changes" = $'A\tdone/three\nD\tplans/three' ]
  [ -z "$left" ]
}

@test "a path git ignores is not committed, and said so by its own status" {
  printf 'notes/\n' >"$repo/.gitignore"
  git -C "$repo" add .gitignore
  git -C "$repo" commit --quiet -m ignore
  mkdir "$repo/notes"
  printf 'a note\n' >"$repo/notes/one"
  printf 'one, changed\n' >"$repo/plans/one"
  before="$(repository_state)"

  run --separate-stderr commit_named_paths "$repo" "a message" plans/one notes/one
  [ "$status" -eq "$COMMIT_PATHS_IGNORED" ]
  [ -z "$output" ]
  after="$(repository_state)"
  [ "$after" = "$before" ]
}

@test "nothing changed in the paths given: no commit, and said so by its own status" {
  printf 'three, changed\n' >"$repo/plans/three"
  before="$(repository_state)"

  run --separate-stderr commit_named_paths "$repo" "a message" plans/one plans/two
  [ "$status" -eq "$COMMIT_PATHS_UNCHANGED" ]
  [ -z "$output" ]
  after="$(repository_state)"
  [ "$after" = "$before" ]
}

@test "git's lock on the repository held by another: no commit, its own status, and the files as they were" {
  printf 'one, changed\n' >"$repo/plans/one"
  printf 'four\n' >"$repo/plans/four"
  before="$(repository_state)"
  index_before="$(git -C "$repo" ls-files --stage)"
  # The file git itself makes while it writes the index.
  touch "$repo/.git/index.lock"

  run --separate-stderr commit_named_paths "$repo" "a message" plans/one plans/four
  [ "$status" -eq "$COMMIT_PATHS_LOCKED" ]
  [ -z "$output" ]
  rm "$repo/.git/index.lock"
  after="$(repository_state)"
  index_after="$(git -C "$repo" ls-files --stage)"
  [ "$after" = "$before" ]
  [ "$index_after" = "$index_before" ]
}

@test "the root itself, a path that leaves the repository, and a path through a link are each refused, with nothing committed" {
  outside="$BATS_TEST_TMPDIR/outside"
  mkdir "$outside"
  printf 'outside\n' >"$outside/file"
  ln -s "$outside" "$repo/elsewhere"
  ln -s "$BATS_TEST_TMPDIR/nothing" "$repo/gone"
  # A link inside the repository, above a real folder.
  mkdir "$repo/plans/sub"
  printf 'sub\n' >"$repo/plans/sub/file"
  ln -s plans "$repo/alias"
  printf 'one, changed\n' >"$repo/plans/one"
  before="$(repository_state)"

  for path in . ../outside/file "$outside/file" elsewhere/file gone/file alias/sub/file; do
    run --separate-stderr commit_named_paths "$repo" "a message" plans/one "$path"
    [ "$status" -eq "$COMMIT_PATHS_REFUSED" ]
    [ -z "$output" ]
    after="$(repository_state)"
  [ "$after" = "$before" ]
  done
}

# A repository at the folder given, with one committed file.
repository_with_file() {
  git init --quiet -b main "$1"
  printf 'inside\n' >"$1/file"
  git -C "$1" add file
  git -C "$1" commit --quiet -m first
}

@test "a path inside a sub-repository is refused, with nothing committed" {
  module="$BATS_TEST_TMPDIR/module"
  repository_with_file "$module"
  # Pinned and checked out; pinned and not checked out; and a repository
  # inside that the project does not pin.
  git -C "$repo" -c protocol.file.allow=always submodule --quiet add "$module" mods/one
  git -C "$repo" -c protocol.file.allow=always submodule --quiet add "$module" mods/two
  git -C "$repo" commit --quiet -m modules
  git -C "$repo" submodule --quiet deinit mods/two
  printf 'inside, changed\n' >"$repo/mods/one/file"
  repository_with_file "$repo/inner"
  printf 'inside, changed\n' >"$repo/inner/file"
  printf 'one, changed\n' >"$repo/plans/one"
  before="$(repository_state)"

  for path in mods/one/file mods/two/file inner/file; do
    run --separate-stderr commit_named_paths "$repo" "a message" plans/one "$path"
    [ "$status" -eq "$COMMIT_PATHS_REFUSED" ]
    [ -z "$output" ]
    after="$(repository_state)"
  [ "$after" = "$before" ]
  done
  module_head="$(git -C "$repo/mods/one" rev-parse HEAD)"
  module_first="$(git -C "$module" rev-parse HEAD)"
  inner_log="$(git -C "$repo/inner" log --format=%s)"
  module_text="$(cat "$repo/mods/one/file")"
  [ "$module_head" = "$module_first" ]
  [ "$inner_log" = "first" ]
  [ "$module_text" = "inside, changed" ]
}
