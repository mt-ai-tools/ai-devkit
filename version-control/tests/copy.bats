# shellcheck disable=SC2034 # make_copy hands the arrays of paths left out and patterns kept on by their names.
bats_require_minimum_version 1.5.0

# Behavior tests for a copy's make and refresh: a copy holding what the
# origins hold and none of the disk's own commits, its sub-repositories at
# their pins or on their origins' default branches, paths left out, pushes
# refused and opened, a failed step failing the whole, and the source left as
# it stood.
#
# Each test builds a throwaway project with a bare origin of its own and one
# sub-repository mounted by a relative url from a bare origin whose default
# branch is trunk, both pushed. The copy is made beside the project.

setup() {
  # Git reads no config but the suite's own: a home of its own for the
  # inherited global level, and no system level.
  export HOME="$BATS_TEST_TMPDIR/home"
  export GIT_CONFIG_NOSYSTEM=1
  export GIT_AUTHOR_NAME=suite GIT_AUTHOR_EMAIL=suite@example.invalid
  export GIT_COMMITTER_NAME=suite GIT_COMMITTER_EMAIL=suite@example.invalid
  top="$(cd "$BATS_TEST_TMPDIR" && pwd -P)"
  mkdir -p "$HOME" "$top/copies"
  part="$BATS_TEST_DIRNAME/.."
  . "$part/lib/words.sh"
  . "$part/../lib/readers/git-variables.sh"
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

  project="$top/project"
  project_remote="$top/project-remote.git"
  module_remote="$top/one-remote.git"
  copy="$top/copies/c1"
  log="$top/copies/c1.log"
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

  standing="$COPY_ON_DEFAULT_BRANCH"
  left_out=()
  kept=(node_modules/)
}

make_copy() {
  run --separate-stderr refresh_copy "$project" "$copy" "$log" "$standing" left_out kept
}

# A make that ended well: status 0, and nothing said.
made() {
  [ "$status" -eq 0 ]
  [ -z "$output" ]
  [ -z "$stderr" ]
}

# A make that failed saying what the word prints, called with the arguments
# after it, on stdout alone, and writing the same to the end of the log.
failed_saying() {
  local reason last expected
  reason="$("$@")"
  [ "$status" -eq 1 ]
  [ "$output" = "$reason" ]
  [ -z "$stderr" ]
  last="$(tail -n 1 "$log")"
  expected="$(copy_failed_log "$reason")"
  [ "$last" = "$expected" ]
}

# A clone of the project's origin elsewhere, as another session's checkout,
# to push from.
other_checkout() {
  git clone --quiet "$project_remote" "$top/other"
}

# A module commit pushed with no project commit pinning it, as sessions push a
# sub-repository before the project's pin moves.
push_module_ahead() {
  echo "$1" >"$top/module-work/file.txt"
  git -C "$top/module-work" commit --quiet -am "module work ahead of the pin"
  git -C "$top/module-work" push --quiet origin trunk
}

# More sub-repositories mounted in the project, m1 to m<count>, each pushed to
# a bare origin of its own, and the project pushed.
mount_modules() {
  local n
  for n in $(seq 1 "$1"); do
    git init --quiet --bare -b main "$top/m$n-remote.git"
    git init --quiet -b main "$top/m$n-work"
    echo "m$n as pushed" >"$top/m$n-work/file.txt"
    git -C "$top/m$n-work" add file.txt
    git -C "$top/m$n-work" commit --quiet -m "m$n work"
    git -C "$top/m$n-work" push --quiet "$top/m$n-remote.git" main
    git -C "$project" -c protocol.file.allow=always submodule --quiet add "$top/m$n-remote.git" "mods/m$n"
  done
  git -C "$project" commit --quiet -m "mount more sub-repositories"
  git -C "$project" push --quiet origin main
}

# A sub-repository of the sub-repository, mounted by a url relative to the
# sub-repository's own origin, pushed, with a commit pushed past its pin.
mount_inner() {
  git init --quiet --bare -b main "$top/inner-remote.git"
  git init --quiet -b main "$top/inner-work"
  echo "inner as pushed" >"$top/inner-work/file.txt"
  git -C "$top/inner-work" add file.txt
  git -C "$top/inner-work" commit --quiet -m "inner work"
  git -C "$top/inner-work" push --quiet "$top/inner-remote.git" main
  git -C "$top/module-work" -c protocol.file.allow=always submodule --quiet add ../inner-remote.git inner
  git -C "$top/module-work" commit --quiet -m "mount inner"
  git -C "$top/module-work" push --quiet origin trunk
  echo "inner ahead of the pin" >"$top/inner-work/file.txt"
  git -C "$top/inner-work" commit --quiet -am "inner ahead"
  git -C "$top/inner-work" push --quiet "$top/inner-remote.git" main
}

head_of() {
  git -C "$1" rev-parse HEAD
}

tip_of() {
  git -C "$1" rev-parse "refs/heads/$2"
}

# The repository's HEAD is the tip of the branch given in the origin given.
at_tip() {
  local head tip
  head="$(head_of "$1")"
  tip="$(tip_of "$2" "$3")"
  [ "$head" = "$tip" ]
}

at_commit() {
  local head
  head="$(head_of "$1")"
  [ "$head" = "$2" ]
}

on_branch() {
  local ref
  ref="$(git -C "$1" symbolic-ref HEAD)"
  [ "$ref" = "refs/heads/$2" ]
}

holds_text() {
  local text
  text="$(cat "$1")"
  [ "$text" = "$2" ]
}

origin_is() {
  local url
  url="$(git -C "$1" remote get-url origin)"
  [ "$url" = "$2" ]
}

push_url_is() {
  local url
  url="$(git -C "$1" remote get-url --push origin)"
  [ "$url" = "$2" ]
}

# The log holds the heading of the step the word names, called with the
# subject of the sub-repository at the path given.
logged_step() {
  local subject step heading
  subject="$(copy_sub_repository_subject_log "$2")"
  step="$("$1" "$subject")"
  heading="$(copy_step_heading_log "$step")"
  grep -qxF "$heading" "$log"
}

# No ref of the repository holds the commit.
nowhere_in() {
  local refs
  refs="$(git -C "$1" for-each-ref --contains "$2" 2>/dev/null)"
  [ -z "$refs" ]
}

# --- What a copy holds.

@test "a copy holds what the origins hold on their default branches, and none of the disk's own commits" {
  echo "project work not pushed" >"$project/notes.txt"
  git -C "$project" commit --quiet -am "project work not pushed"
  git -C "$project" tag local-only
  git -C "$project" switch --quiet -c side
  git -C "$project" commit --quiet --allow-empty -m "side work not pushed"
  git -C "$project/mods/one" switch --quiet -c module-side
  git -C "$project/mods/one" commit --quiet --allow-empty -m "module work not pushed"
  project_local="$(tip_of "$project" side)"
  module_local="$(head_of "$project/mods/one")"
  make_copy
  made
  at_tip "$copy" "$project_remote" main
  on_branch "$copy" main
  at_tip "$copy/mods/one" "$module_remote" trunk
  on_branch "$copy/mods/one" trunk
  holds_text "$copy/notes.txt" "project as pushed"
  nowhere_in "$copy" "$project_local"
  tagged="$(git -C "$project" rev-parse local-only)"
  nowhere_in "$copy" "$tagged"
  nowhere_in "$copy/mods/one" "$module_local"
}

@test "a relative url is read as git reads it, against the origin of the repository that records it" {
  mount_inner
  make_copy
  made
  origin_is "$copy/mods/one" "$module_remote"
  origin_is "$copy/mods/one/inner" "$top/inner-remote.git"
}

@test "on their default branches, sub-repositories and theirs stand on what their origins hold, ahead of the pins" {
  mount_inner
  push_module_ahead "module ahead of the pin"
  make_copy
  made
  holds_text "$copy/mods/one/file.txt" "module ahead of the pin"
  holds_text "$copy/mods/one/inner/file.txt" "inner ahead of the pin"
  on_branch "$copy/mods/one/inner" main
}

@test "at their pins, sub-repositories and theirs stand detached at the commits pinned, though their origins moved on" {
  mount_inner
  other_checkout
  git -C "$top/other" -c protocol.file.allow=always submodule --quiet update --init mods/one
  git -C "$top/other/mods/one" fetch --quiet origin
  git -C "$top/other/mods/one" checkout --quiet origin/trunk
  git -C "$top/other" commit --quiet -am "pin the module that mounts inner"
  git -C "$top/other" push --quiet origin main
  pinned="$(git -C "$top/other" rev-parse HEAD:mods/one)"
  inner_pinned="$(git -C "$top/module-work" rev-parse HEAD:inner)"
  push_module_ahead "module ahead of the pin"
  standing="$COPY_AT_PINS"
  make_copy
  made
  at_commit "$copy/mods/one" "$pinned"
  at_commit "$copy/mods/one/inner" "$inner_pinned"
  run git -C "$copy/mods/one" symbolic-ref --quiet HEAD
  [ "$status" -ne 0 ]
  holds_text "$copy/mods/one/inner/file.txt" "inner as pushed"
}

@test "at their pins, a pin no branch of its origin holds fails the make, though the disk holds the commit" {
  git -C "$project/mods/one" commit --quiet --allow-empty -m "module work not pushed"
  git -C "$project" commit --quiet -am "pin work not pushed"
  git -C "$project" push --quiet origin main
  standing="$COPY_AT_PINS"
  make_copy
  subject="$(copy_sub_repository_subject_log mods/one)"
  failed_saying copy_pin_not_on_origin_note "$subject"
}

@test "a sub-repository mounted since the disk was updated is cloned from its origin" {
  git init --quiet --bare -b main "$top/new-remote.git"
  git init --quiet -b main "$top/new-work"
  echo "new as pushed" >"$top/new-work/file.txt"
  git -C "$top/new-work" add file.txt
  git -C "$top/new-work" commit --quiet -m "new work"
  git -C "$top/new-work" push --quiet "$top/new-remote.git" main
  other_checkout
  git -C "$top/other" -c protocol.file.allow=always submodule --quiet add ../new-remote.git mods/new
  git -C "$top/other" commit --quiet -m "mount new"
  git -C "$top/other" push --quiet origin main
  make_copy
  made
  [ ! -e "$project/mods/new/file.txt" ]
  holds_text "$copy/mods/new/file.txt" "new as pushed"
  logged_step copy_clone_from_origin_step_log mods/new
}

@test "more sub-repositories than are fetched at once each land on what their origins hold" {
  count=$((COPY_FETCHES_AT_ONCE + 2))
  mount_modules "$count"
  for n in $(seq 1 "$count"); do
    echo "m$n ahead of the pin" >"$top/m$n-work/file.txt"
    git -C "$top/m$n-work" commit --quiet -am "m$n ahead"
    git -C "$top/m$n-work" push --quiet "$top/m$n-remote.git" main
  done
  make_copy
  made
  for n in $(seq 1 "$count"); do
    holds_text "$copy/mods/m$n/file.txt" "m$n ahead of the pin"
  done
}

# --- Paths left out.

@test "a left-out folder and file are absent, and git refuses to add either back" {
  mkdir -p "$project/plans"
  echo "a plan" >"$project/plans/one.md"
  echo "settings" >"$project/settings.env"
  git -C "$project" add plans settings.env
  git -C "$project" commit --quiet -m "kept for the kit"
  git -C "$project" push --quiet origin main
  left_out=(plans settings.env)
  make_copy
  made
  [ ! -e "$copy/plans" ]
  [ ! -e "$copy/settings.env" ]
  [ -e "$copy/notes.txt" ]
  mkdir -p "$copy/plans"
  echo "a plan written in the copy" >"$copy/plans/two.md"
  run git -C "$copy" add plans/two.md
  [ "$status" -ne 0 ]
  echo "settings written in the copy" >"$copy/settings.env"
  run git -C "$copy" add settings.env
  [ "$status" -ne 0 ]
  staged="$(git -C "$copy" diff --cached --name-only)"
  [ -z "$staged" ]
}

@test "a left-out path holding wildcard characters leaves out only itself" {
  echo "starred" >"$project/w*"
  echo "plain" >"$project/wx"
  git -C "$project" add "w*" wx
  git -C "$project" commit --quiet -m "a name with a wildcard"
  git -C "$project" push --quiet origin main
  left_out=("w*")
  make_copy
  made
  [ ! -e "$copy/w*" ]
  holds_text "$copy/wx" plain
}

@test "a sub-repository inside a left-out path is neither cloned nor checked out" {
  left_out=(mods)
  make_copy
  made
  [ ! -e "$copy/mods" ]
}

@test "a refresh leaving nothing out brings back what an earlier make left out" {
  left_out=(notes.txt)
  make_copy
  made
  left_out=()
  make_copy
  made
  holds_text "$copy/notes.txt" "project as pushed"
}

@test "a left-out path that is empty, absolute, option-shaped or climbing fails the make" {
  for path in "" /notes.txt -notes.txt ../notes.txt mods/../notes.txt $'notes\n.txt'; do
    rm -rf -- "$copy"
    left_out=("$path")
    make_copy
    failed_saying copy_left_out_path_bad_note
  done
}

# --- A refresh.

@test "a refresh brings the copy to what the origins hold now, clearing all but the patterns kept" {
  make_copy
  made
  echo "stray edit" >"$copy/notes.txt"
  echo "stray file" >"$copy/stray.txt"
  echo "stray module edit" >"$copy/mods/one/file.txt"
  mkdir -p "$copy/node_modules" "$copy/mods/one/node_modules"
  echo "installed" >"$copy/node_modules/kept.txt"
  echo "installed" >"$copy/mods/one/node_modules/kept.txt"
  git -C "$copy" commit --quiet --allow-empty -m "a commit in the copy"
  other_checkout
  echo "project pushed later" >"$top/other/notes.txt"
  git -C "$top/other" commit --quiet -am "later project work"
  git -C "$top/other" push --quiet origin main
  push_module_ahead "module pushed later"
  make_copy
  made
  at_tip "$copy" "$project_remote" main
  holds_text "$copy/notes.txt" "project pushed later"
  holds_text "$copy/mods/one/file.txt" "module pushed later"
  [ ! -e "$copy/stray.txt" ]
  [ -e "$copy/node_modules/kept.txt" ]
  [ -e "$copy/mods/one/node_modules/kept.txt" ]
}

# --- Pushes.

@test "pushes are refused in every repository, and opened and closed again for the whole copy" {
  mount_inner
  make_copy
  made
  git -C "$copy/mods/one/inner" commit --quiet --allow-empty -m "inner work in the copy"
  run git -C "$copy/mods/one/inner" push --quiet origin HEAD:refs/heads/main
  [ "$status" -ne 0 ]
  run git -C "$copy" push --quiet origin HEAD:refs/heads/main
  [ "$status" -ne 0 ]
  open_copy_pushes "$copy"
  git -C "$copy/mods/one/inner" push --quiet origin HEAD:refs/heads/main
  at_tip "$copy/mods/one/inner" "$top/inner-remote.git" main
  push_url_is "$copy" "$project_remote"
  push_url_is "$copy/mods/one" "$module_remote"
  close_copy_pushes "$copy"
  for repo in "$copy" "$copy/mods/one" "$copy/mods/one/inner"; do
    run git -C "$repo" push --quiet origin HEAD:refs/heads/elsewhere
    [ "$status" -ne 0 ]
  done
}

@test "a push from a copy fails, though a repository stands in its folder under the name of a plain word" {
  make_copy
  made
  git init --quiet --bare "$copy/copies never push"
  run git -C "$copy" push --quiet origin HEAD:refs/heads/elsewhere
  [ "$status" -ne 0 ]
  refs="$(git -C "$copy/copies never push" for-each-ref)"
  [ -z "$refs" ]
}

@test "a refresh refuses pushes again in a copy that was opened" {
  make_copy
  made
  open_copy_pushes "$copy"
  make_copy
  made
  run git -C "$copy/mods/one" push --quiet origin HEAD:refs/heads/elsewhere
  [ "$status" -ne 0 ]
}

# --- Failures.

@test "a fetch that fails among several fails the make once all have ended, naming its sub-repository" {
  mount_modules 3
  mv "$top/m2-remote.git" "$top/m2-gone.git"
  make_copy
  subject="$(copy_sub_repository_subject_log mods/m2)"
  failed_saying copy_fetch_step_log "$subject"
  for n in 1 3; do
    logged_step copy_fetch_step_log "mods/m$n"
  done
}

@test "a sub-repository whose committed .gitmodules cannot be read fails the make" {
  printf '[submodule "inner"\n\tpath = inner\n' >"$top/module-work/.gitmodules"
  git -C "$top/module-work" add .gitmodules
  git -C "$top/module-work" commit --quiet -m "a .gitmodules git cannot read"
  git -C "$top/module-work" push --quiet origin trunk
  make_copy
  subject="$(copy_sub_repository_subject_log mods/one)"
  failed_saying copy_read_gitmodules_note "$subject"
}

@test "a folder holding something that is not a repository of its own is refused, and left as it was" {
  mkdir -p "$copy"
  echo "someone's file" >"$copy/file.txt"
  make_copy
  failed_saying copy_folder_taken_note "$copy"
  holds_text "$copy/file.txt" "someone's file"
}

@test "a source whose origin is not exactly one url is refused" {
  git -C "$project" config --add remote.origin.url ""
  make_copy
  failed_saying copy_source_origin_not_one_url_note
  [ ! -e "$copy" ]
}

@test "a standing other than the two words is refused" {
  standing=main
  make_copy
  failed_saying copy_unknown_standing_note main
  [ ! -e "$copy" ]
}

@test "nothing in the source changes: its tree, its index and its config stand as they stood" {
  echo "local secret" >"$project/secret.env"
  echo "uncommitted edit" >"$project/notes.txt"
  echo "staged" >"$project/staged.txt"
  git -C "$project" add staged.txt
  echo "module edit" >"$project/mods/one/file.txt"
  snapshot() {
    git -C "$project" --no-optional-locks status --porcelain=v2 --ignore-submodules=none
    git -C "$project/mods/one" --no-optional-locks status --porcelain=v2
    (set -o pipefail; cd "$project" && find . -type f | LC_ALL=C sort | xargs -d '\n' cksum)
  }
  before="$(snapshot)"
  make_copy
  made
  after="$(snapshot)"
  [ "$after" = "$before" ]
  [ ! -e "$copy/secret.env" ]
  [ ! -e "$copy/staged.txt" ]
  holds_text "$copy/notes.txt" "project as pushed"
}
