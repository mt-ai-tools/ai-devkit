# shellcheck disable=SC2034 # make_copy hands the arrays of paths left out and patterns kept on by their names.
bats_require_minimum_version 1.5.0

# Behavior tests for the reading of a copy's unsaved work and the removal of a
# copy: each kind of work read in the project and in a sub-repository, with
# sub-repositories at their pins and on their origins' default branches, and
# named where a removal keeps the copy; what the make left changed read as
# nobody's work until it changes again; a copy that cannot be read kept; a
# clean copy removed with its record and its log; a removal of whatever a
# copy holds; and every path that is no copy of the project in the folder
# refused.
#
# Each test builds a throwaway project with a bare origin of its own and one
# sub-repository mounted by a relative url from a bare origin whose default
# branch is trunk, both pushed. Copies are made in the pool's folder for one
# kind, each with the record a make writes.

setup() {
  # Git reads no config but the suite's own: a home of its own for the
  # inherited global level, and no system level.
  export HOME="$BATS_TEST_TMPDIR/home"
  export GIT_CONFIG_NOSYSTEM=1
  export GIT_AUTHOR_NAME=suite GIT_AUTHOR_EMAIL=suite@example.invalid
  export GIT_COMMITTER_NAME=suite GIT_COMMITTER_EMAIL=suite@example.invalid
  top="$(cd "$BATS_TEST_TMPDIR" && pwd -P)"
  mkdir -p "$HOME"
  part="$BATS_TEST_DIRNAME/.."
  . "$part/../lib/readers/copy-record.sh"
  . "$part/lib/words.sh"
  . "$part/../lib/readers/git-variables.sh"
  . "$part/lib/hold-text.sh"
  . "$part/lib/origin.sh"
  . "$part/lib/repository.sh"
  . "$part/lib/committed-modules.sh"
  . "$part/lib/copy-steps.sh"
  . "$part/lib/copy-pushes.sh"
  . "$part/lib/copy-fetches.sh"
  . "$part/lib/copy-left-out.sh"
  . "$part/lib/copy-repository.sh"
  . "$part/lib/copy-sub-repositories.sh"
  . "$part/lib/copy.sh"
  . "$part/lib/copy-record.sh"
  . "$part/lib/asking-program.sh"
  . "$part/lib/pool.sh"
  . "$part/lib/copy-changes.sh"
  . "$part/lib/copy-commits.sh"
  . "$part/lib/copy-processes.sh"
  . "$part/lib/unsaved-work.sh"
  . "$part/lib/copy-removal.sh"

  project="$top/project"
  project_remote="$top/project-remote.git"
  module_remote="$top/one-remote.git"
  git init --quiet --bare -b main "$project_remote"
  git init --quiet --bare -b trunk "$module_remote"

  git init --quiet -b trunk "$top/module-work"
  git -C "$top/module-work" remote add origin "$module_remote"
  echo "module as pushed" >"$top/module-work/file.txt"
  git -C "$top/module-work" add file.txt
  git -C "$top/module-work" commit --quiet -m "module work"
  git -C "$top/module-work" push --quiet origin trunk

  git init --quiet -b main "$project"
  git -C "$project" remote add origin "$project_remote"
  git -C "$project" -c protocol.file.allow=always submodule --quiet add ../one-remote.git mods/one
  echo "project as pushed" >"$project/notes.txt"
  printf 'node_modules/\n' >"$project/.gitignore"
  git -C "$project" add notes.txt .gitignore
  git -C "$project" commit --quiet -m "project work"
  git -C "$project" push --quiet origin main

  folder="$(make_copies_folder "$top/pool" clean)"
  left_out=()
  kept=(node_modules/)
  started=()
}

teardown() {
  local pid
  for pid in "${started[@]}"; do
    kill "$pid" 2>/dev/null || true
  done
}

# Makes a copy named as given in the pool's folder, with the standing given,
# and writes its record as a make does, naming what the make left changed.
# Takes the folder, the name and the standing.
make_copy() {
  local made_in="$1" name="$2" standing="$3" copy log left
  copy="$made_in/$name"
  log="$(copy_log_path "$copy")"
  refresh_copy "$project" "$copy" "$log" "$standing" left_out kept >/dev/null
  left="$(read_copy_changes "$copy" "$standing")"
  write_copy_record "$copy" "$project" "" "$left" "$name"
}

# The record's list of what the make left changed.
left_by_make() {
  local text
  text="$(read_copy_record "$1")"
  copy_record_changed "$text"
}

# Runs the step named once in each place under each standing, each time in a
# fresh copy, and then the check named. The step takes the repository and
# a file it has committed; the check takes the copy, the standing, and the
# name the words give the place, then the prefix its files take from the
# copy's root and the file.
in_each_place() {
  local step="$1" check="$2" standing project_subject
  project_subject="$(copy_project_subject_log)"
  for standing in "$COPY_AT_PINS" "$COPY_ON_DEFAULT_BRANCH"; do
    make_copy "$folder" "project-$standing" "$standing"
    "$step" "$folder/project-$standing" notes.txt
    "$check" "$folder/project-$standing" "$standing" "$project_subject" "" notes.txt
    make_copy "$folder" "sub-$standing" "$standing"
    "$step" "$folder/sub-$standing/mods/one" file.txt
    "$check" "$folder/sub-$standing" "$standing" mods/one mods/one/ file.txt
  done
}

# The reading of what a refresh would lose ends well and says the piece; with
# no piece, it says nothing. Takes the copy, the standing and the piece.
refresh_names() {
  local left
  left="$(left_by_make "$1")"
  run --separate-stderr read_refresh_losses "$1" "$2" "$left"
  [ "$status" -eq 0 ]
  if [ -n "${3-}" ]; then
    [[ "$output" == *"$3"* ]]
  else
    [ -z "$output" ]
  fi
}

# A removal keeps the copy, its record and its log, and names the piece.
# Takes the copy, the standing and the piece.
removal_keeps_naming() {
  local kept_words record log
  run --separate-stderr remove_copy "$project" "$folder" "$1" "$2" "$COPY_REMOVE_IF_CLEAN"
  [ "$status" -eq 1 ]
  kept_words="$(remove_kept_note "$1" "")"
  [[ "$output" == "$kept_words"* ]]
  [[ "$output" == *"$3"* ]]
  record="$(copy_record_path "$1")"
  log="$(copy_log_path "$1")"
  [ -d "$1" ]
  [ -f "$record" ]
  [ -f "$log" ]
}

# A removal takes the copy, its record and its log, and leaves nothing set
# aside. Takes the copy, the standing, and how, a removal if clean where none
# is given.
removal_removes() {
  local leftovers record log
  run --separate-stderr remove_copy "$project" "$folder" "$1" "$2" "${3:-$COPY_REMOVE_IF_CLEAN}"
  [ "$status" -eq 0 ]
  [ -z "$output" ]
  record="$(copy_record_path "$1")"
  log="$(copy_log_path "$1")"
  [ ! -e "$1" ]
  [ ! -e "$record" ]
  [ ! -e "$log" ]
  leftovers="$(find "$folder" -mindepth 1 -maxdepth 1 -name '.*')"
  [ -z "$leftovers" ]
}

# A removal, asked to remove whatever the path given holds, refuses it.
removal_refuses() {
  local refused
  run --separate-stderr remove_copy "$project" "$folder" "$1" "$COPY_AT_PINS" "$COPY_REMOVE_WHATEVER_IT_HOLDS"
  [ "$status" -eq 1 ]
  refused="$(remove_not_a_copy_note "$1")"
  [ "$output" = "$refused" ]
}

# Both readings fail, saying nothing. Takes the copy and the standing.
readings_fail() {
  local left
  left="$(left_by_make "$1")"
  run --separate-stderr read_refresh_losses "$1" "$2" "$left"
  [ "$status" -eq 1 ]
  [ -z "$output" ]
  run --separate-stderr read_removal_losses "$1" "$2" "$left"
  [ "$status" -eq 1 ]
  [ -z "$output" ]
}

# A removal ends 1, saying what the word named prints, called with the
# arguments after it. Takes the copy, the standing and how, then the word.
removal_fails_saying() {
  local copy="$1" standing="$2" how="$3" expected
  shift 3
  run --separate-stderr remove_copy "$project" "$folder" "$copy" "$standing" "$how"
  [ "$status" -eq 1 ]
  expected="$("$@")"
  [ "$output" = "$expected" ]
}

# A removal of the clean copy given, cut short by a folder it may not empty:
# the copy and its record gone from their places, what is left of the copy in
# the folder set aside, and the words naming that folder. The folder is named
# only once the removal has run.
removal_cut_short() {
  local copy="$1" record expected
  local -a aside=()
  run --separate-stderr remove_copy "$project" "$folder" "$copy" "$COPY_AT_PINS" "$COPY_REMOVE_IF_CLEAN"
  aside=("$folder"/.removing.*)
  chmod u+w "${aside[0]}/${copy##*/}/node_modules/locked"
  [ "$status" -eq 1 ]
  expected="$(remove_cut_short_note "$copy" "${aside[0]}")"
  [ "$output" = "$expected" ]
  record="$(copy_record_path "$copy")"
  [ ! -e "$copy" ]
  [ ! -e "$record" ]
  [ -d "${aside[0]}/${copy##*/}" ]
}

# Moves the HEAD of the sub-repository's own repository aside, so it is no
# repository at all.
break_sub_repository() {
  local git_dir
  git_dir="$(git -C "$1/mods/one" rev-parse --absolute-git-dir)"
  mv "$git_dir/HEAD" "$git_dir/HEAD.aside"
}

# --- Steps that leave work, or none, in a repository. Each takes the
# repository and a file it has committed.

change_file() {
  echo "changed in the copy" >"$1/$2"
}

delete_file() {
  rm "$1/$2"
}

add_untracked_file() {
  echo "new in the copy" >"$1/new.txt"
}

add_ignored_file() {
  local exclude
  exclude="$(git -C "$1" rev-parse --path-format=absolute --git-path info/exclude)"
  mkdir -p "${exclude%/*}"
  printf 'scratch/\n' >>"$exclude"
  mkdir -p "$1/scratch"
  echo "ignored" >"$1/scratch/notes.txt"
}

commit_file() {
  echo "committed in the copy" >"$1/committed.txt"
  git -C "$1" add committed.txt
  git -C "$1" commit --quiet -m "not pushed"
}

# A commit on the default branch alone: what is checked out is left at the
# origin's default branch.
commit_on_default_branch() {
  commit_file "$1"
  git -C "$1" checkout --quiet --detach refs/remotes/origin/HEAD
}

commit_detached() {
  git -C "$1" checkout --quiet --detach
  commit_file "$1"
}

commit_on_side_branch() {
  git -C "$1" checkout --quiet -b side
  commit_file "$1"
  git -C "$1" checkout --quiet -
}

add_pushed_branch() {
  git -C "$1" branch side
}

stash_change() {
  change_file "$1" "$2"
  git -C "$1" stash --quiet
}

# --- Checks. Each takes the copy, the standing, the place's name, the prefix
# of its files and the file.

file_not_committed_is_work() {
  local piece
  piece="$(unsaved_not_committed_note "$4$5")"
  refresh_names "$1" "$2" "$piece"
  removal_keeps_naming "$1" "$2" "$piece"
}

untracked_file_is_work() {
  local piece
  piece="$(unsaved_not_committed_note "${4}new.txt")"
  refresh_names "$1" "$2" "$piece"
  removal_keeps_naming "$1" "$2" "$piece"
}

commits_not_pushed_are_work() {
  local piece
  piece="$(unsaved_not_pushed_note "$3")"
  refresh_names "$1" "$2" "$piece"
  removal_keeps_naming "$1" "$2" "$piece"
}

other_branch_is_removal_work() {
  local piece
  refresh_names "$1" "$2"
  piece="$(unsaved_other_branches_note "$3")"
  removal_keeps_naming "$1" "$2" "$piece"
}

stash_is_removal_work() {
  local piece
  refresh_names "$1" "$2"
  piece="$(unsaved_stashed_note "$3")"
  removal_keeps_naming "$1" "$2" "$piece"
}

is_no_work() {
  refresh_names "$1" "$2"
  removal_removes "$1" "$2"
}

# --- Each kind of unsaved work.

@test "a file changed and not committed is work, in each place under each standing" {
  in_each_place change_file file_not_committed_is_work
}

@test "a file deleted and not committed is work, in each place under each standing" {
  in_each_place delete_file file_not_committed_is_work
}

@test "an untracked file is work, in each place under each standing" {
  in_each_place add_untracked_file untracked_file_is_work
}

@test "a file git ignores is no work, in each place under each standing" {
  in_each_place add_ignored_file is_no_work
}

@test "a commit only the default branch holds, not pushed, is work, in each place with that branch" {
  local standing project_subject
  project_subject="$(copy_project_subject_log)"
  for standing in "$COPY_AT_PINS" "$COPY_ON_DEFAULT_BRANCH"; do
    make_copy "$folder" "project-$standing" "$standing"
    commit_on_default_branch "$folder/project-$standing"
    commits_not_pushed_are_work "$folder/project-$standing" "$standing" "$project_subject"
  done
  # Only on the default branch does a sub-repository have that branch: at its
  # pin it stands detached, with no branch of its own.
  make_copy "$folder" sub "$COPY_ON_DEFAULT_BRANCH"
  commit_on_default_branch "$folder/sub/mods/one"
  commits_not_pushed_are_work "$folder/sub" "$COPY_ON_DEFAULT_BRANCH" mods/one
}

@test "a commit on what is checked out, detached, not pushed is work, in each place under each standing" {
  in_each_place commit_detached commits_not_pushed_are_work
}

@test "a commit only another local branch holds is work to a removal, not to a refresh" {
  in_each_place commit_on_side_branch other_branch_is_removal_work
}

@test "a branch holding only pushed commits is no work" {
  in_each_place add_pushed_branch is_no_work
}

@test "a stash is work to a removal, not to a refresh" {
  in_each_place stash_change stash_is_removal_work
}

@test "a process working inside the copy keeps it from a removal" {
  local worker piece
  make_copy "$folder" c1 "$COPY_AT_PINS"
  (cd "$folder/c1/mods/one" && exec sleep 60) &
  worker="$!"
  started+=("$worker")
  piece="$(unsaved_process_inside_note)"
  removal_keeps_naming "$folder/c1" "$COPY_AT_PINS" "$piece"
  kill "$worker"
  wait "$worker" || true
  removal_removes "$folder/c1" "$COPY_AT_PINS"
}

@test "at their pins a sub-repository moved off its pin is work; on the default branch one moved past its pin is none" {
  local piece
  make_copy "$folder" on-branch "$COPY_ON_DEFAULT_BRANCH"
  echo "module ahead of the pin" >"$top/module-work/file.txt"
  git -C "$top/module-work" commit --quiet -am "module work ahead of the pin"
  git -C "$top/module-work" push --quiet origin trunk

  make_copy "$folder" pinned "$COPY_AT_PINS"
  git -C "$folder/pinned/mods/one" checkout --quiet --detach refs/remotes/origin/trunk
  piece="$(unsaved_not_committed_note mods/one)"
  refresh_names "$folder/pinned" "$COPY_AT_PINS" "$piece"
  removal_keeps_naming "$folder/pinned" "$COPY_AT_PINS" "$piece"

  # A session brings in what the origin's default branch gained since the make.
  git -C "$folder/on-branch/mods/one" fetch --quiet origin
  git -C "$folder/on-branch/mods/one" merge --quiet --ff-only refs/remotes/origin/trunk
  is_no_work "$folder/on-branch" "$COPY_ON_DEFAULT_BRANCH"
}

@test "a file the make left changed is no work, until it is changed again" {
  local standing copy log left piece
  for standing in "$COPY_AT_PINS" "$COPY_ON_DEFAULT_BRANCH"; do
    copy="$folder/c-$standing"
    log="$(copy_log_path "$copy")"
    refresh_copy "$project" "$copy" "$log" "$standing" left_out kept >/dev/null
    echo "rewritten by the make" >"$copy/notes.txt"
    echo "rewritten by the make" >"$copy/mods/one/file.txt"
    left="$(read_copy_changes "$copy" "$standing")"
    write_copy_record "$copy" "$project" "" "$left" "c-$standing"
    refresh_names "$copy" "$standing"

    echo "changed again by a session" >"$copy/mods/one/file.txt"
    piece="$(unsaved_not_committed_note mods/one/file.txt)"
    refresh_names "$copy" "$standing" "$piece"
    removal_keeps_naming "$copy" "$standing" "$piece"
    [[ "$output" != *notes.txt* ]]
  done
}

@test "a copy with a repository that cannot be read is kept, as holding work" {
  local standing copy piece
  for standing in "$COPY_AT_PINS" "$COPY_ON_DEFAULT_BRANCH"; do
    copy="$folder/c-$standing"
    make_copy "$folder" "c-$standing" "$standing"
    break_sub_repository "$copy"
    readings_fail "$copy" "$standing"
    piece="$(unsaved_unreadable_note)"
    removal_keeps_naming "$copy" "$standing" "$piece"
  done
}

# --- The removal.

@test "a clean copy is removed with its record and its log, under each standing" {
  local standing log
  for standing in "$COPY_AT_PINS" "$COPY_ON_DEFAULT_BRANCH"; do
    make_copy "$folder" "c-$standing" "$standing"
    log="$(copy_log_path "$folder/c-$standing")"
    [ -s "$log" ]
    is_no_work "$folder/c-$standing" "$standing"
  done
}

@test "a copy is removed whatever it holds where its caller says so, an unreadable one too" {
  make_copy "$folder" c1 "$COPY_ON_DEFAULT_BRANCH"
  change_file "$folder/c1" notes.txt
  add_untracked_file "$folder/c1/mods/one"
  removal_removes "$folder/c1" "$COPY_ON_DEFAULT_BRANCH" "$COPY_REMOVE_WHATEVER_IT_HOLDS"

  make_copy "$folder" c2 "$COPY_AT_PINS"
  break_sub_repository "$folder/c2"
  removal_removes "$folder/c2" "$COPY_AT_PINS" "$COPY_REMOVE_WHATEVER_IT_HOLDS"
}

@test "a removal asked for in a way it does not take is refused, the copy kept" {
  make_copy "$folder" c1 "$COPY_AT_PINS"
  removal_fails_saying "$folder/c1" "$COPY_AT_PINS" everything \
    remove_unknown_how_note "$COPY_REMOVE_IF_CLEAN" "$COPY_REMOVE_WHATEVER_IT_HOLDS"
  [ -d "$folder/c1" ]
}

@test "a copy outside the pool's folder is refused" {
  mkdir "$top/elsewhere"
  make_copy "$top/elsewhere" c1 "$COPY_AT_PINS"
  removal_refuses "$top/elsewhere/c1"
  removal_refuses "$folder/../../elsewhere/c1"
  cd "$top/elsewhere"
  removal_refuses c1
  [ -d "$top/elsewhere/c1" ]
}

@test "a folder in the pool's folder with no record is refused" {
  local record
  make_copy "$folder" c1 "$COPY_AT_PINS"
  record="$(copy_record_path "$folder/c1")"
  rm "$record"
  removal_refuses "$folder/c1"
  [ -d "$folder/c1" ]
  mkdir "$folder/plain"
  removal_refuses "$folder/plain"
  [ -d "$folder/plain" ]
}

@test "a copy of another project is left alone" {
  local left
  make_copy "$folder" c1 "$COPY_AT_PINS"
  left="$(left_by_make "$folder/c1")"
  write_copy_record "$folder/c1" "$top/other-project" "" "$left" c1
  removal_refuses "$folder/c1"
  [ -d "$folder/c1" ]
}

@test "a link in the pool's folder to a copy elsewhere is refused" {
  local record linked_record
  mkdir "$top/elsewhere"
  make_copy "$top/elsewhere" c1 "$COPY_AT_PINS"
  ln -s "$top/elsewhere/c1" "$folder/c1"
  record="$(copy_record_path "$top/elsewhere/c1")"
  linked_record="$(copy_record_path "$folder/c1")"
  cp "$record" "$linked_record"
  removal_refuses "$folder/c1"
  [ -d "$top/elsewhere/c1" ]
}

@test "a deletion cut short leaves no copy, only a folder set aside" {
  make_copy "$folder" c1 "$COPY_AT_PINS"
  mkdir -p "$folder/c1/node_modules/locked"
  touch "$folder/c1/node_modules/locked/file"
  chmod a-w "$folder/c1/node_modules/locked"
  removal_cut_short "$folder/c1"
}
