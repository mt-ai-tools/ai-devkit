# shellcheck disable=SC2031 # The project the library's push changes in its subshell is a local of its own.
bats_require_minimum_version 1.5.0

# Behavior tests for the push of a repository's default branch: the project
# and a sub-repository it names pushed to their origins, and every stranger
# refused with one line on stderr and nothing pushed.
#
# Each test builds a throwaway project: a committed .gitmodules naming one
# sub-repository, its repository, a bare origin for each that already holds
# their first commit, and the kit's version control copied into the project.
# Each case runs twice, once with the kit mounted as a sub-repository of the
# project and once kept as a plain folder in it. The command runs from a
# folder outside the project, so a project read from the caller's folder
# fails. The sub-repository's origin names trunk as its default branch, so a
# push of main by name fails too.

setup() {
  # Git reads no config but the suite's own: a home of its own for the
  # inherited global level, and no system level.
  export HOME="$BATS_TEST_TMPDIR/home"
  export GIT_CONFIG_NOSYSTEM=1
  export GIT_AUTHOR_NAME=suite GIT_AUTHOR_EMAIL=suite@example.invalid
  export GIT_COMMITTER_NAME=suite GIT_COMMITTER_EMAIL=suite@example.invalid
  mkdir -p "$HOME" "$BATS_TEST_TMPDIR/elsewhere"
  part="$BATS_TEST_DIRNAME/.."
  . "$part/lib/words.sh"

  project="$BATS_TEST_TMPDIR/project"
  module="$project/mods/one"
  kit="$project/tools/kit"
  script="$kit/version-control/bin/push-main.sh"
  project_remote="$BATS_TEST_TMPDIR/project-remote.git"
  module_remote="$BATS_TEST_TMPDIR/one-remote.git"
  kit_remote="$BATS_TEST_TMPDIR/kit-remote.git"
  elsewhere_remote="$BATS_TEST_TMPDIR/elsewhere-remote.git"
  git init --quiet --bare -b main "$project_remote"
  git init --quiet --bare -b trunk "$module_remote"
  git init --quiet --bare -b main "$kit_remote"
  git init --quiet --bare -b main "$elsewhere_remote"
  cd "$BATS_TEST_TMPDIR/elsewhere" || return
}

# The kit's version control, copied into the folder given.
lay_kit() {
  mkdir -p "$1/version-control"
  cp -R "$part/bin" "$part/lib" "$1/version-control/"
}

# A repository at the folder, on the branch given, with one commit and the
# origin given.
repository_with_origin() {
  local dir="$1" branch="$2" remote="$3"
  git init --quiet -b "$branch" "$dir"
  git -C "$dir" commit --quiet --allow-empty -m "first"
  git -C "$dir" remote add origin "$remote"
}

# The same, where origin holds that first commit, with one more commit on top
# that origin lacks.
repository_ahead_of_origin() {
  local dir="$1" branch="$2"
  repository_with_origin "$@"
  git -C "$dir" push --quiet origin "$branch"
  git -C "$dir" commit --quiet --allow-empty -m "work"
}

# The project, with the kit mounted as given: as a sub-repository, or as a
# plain folder.
build_project() {
  repository_ahead_of_origin "$module" trunk "$module_remote"
  git init --quiet -b main "$project"
  git -C "$project" remote add origin "$project_remote"
  printf '[submodule "mods/one"]\n\tpath = mods/one\n\turl = %s\n' "$module_remote" >"$project/.gitmodules"
  if [ "$1" = sub-repository ]; then
    git init --quiet -b main "$kit"
    lay_kit "$kit"
    git -C "$kit" add version-control
    git -C "$kit" commit --quiet -m "kit"
    printf '[submodule "tools/kit"]\n\tpath = tools/kit\n\turl = %s\n' "$kit_remote" >>"$project/.gitmodules"
  else
    lay_kit "$kit"
  fi
  # git warns of each repository added inside another, which is what a pin is.
  git -C "$project" add .gitmodules mods/one tools/kit 2>/dev/null
  git -C "$project" commit --quiet -m "first"
  git -C "$project" push --quiet origin main
  git -C "$project" commit --quiet --allow-empty -m "work"
  remote_refs_before
}

# Each origin's refs, as setup left them.
remote_refs_before() {
  local remote
  for remote in "$project_remote" "$module_remote" "$kit_remote" "$elsewhere_remote"; do
    git -C "$remote" for-each-ref >"$remote.refs"
  done
}

# The origin's refs are as setup left them.
unchanged() {
  local now before
  now="$(git -C "$1" for-each-ref)"
  before="$(cat "$1.refs")"
  [ "$now" = "$before" ]
}

nothing_pushed() {
  unchanged "$project_remote"
  unchanged "$module_remote"
  unchanged "$kit_remote"
  unchanged "$elsewhere_remote"
}

# The origin's branch holds the repository's branch, as it stands.
pushed() {
  local repo="$1" remote="$2" branch="$3" remote_tip local_tip
  remote_tip="$(git -C "$remote" rev-parse "refs/heads/$branch")"
  local_tip="$(git -C "$repo" rev-parse "refs/heads/$branch")"
  [ "$remote_tip" = "$local_tip" ]
}

push_main() {
  run --separate-stderr "$script" "$@"
}

# A refusal saying what the push word prints, called with the arguments after
# it: status 1, that one line on stderr, nothing on stdout, nothing pushed.
refused_saying() {
  local reason expected
  reason="$("$@")"
  expected="$(version_control_refused_note "$VERSION_CONTROL_PUSH_NAME" "$reason")"
  [ "$status" -eq 1 ]
  [ "$stderr" = "$expected" ]
  [ -z "$output" ]
  nothing_pushed
}

# --- Each case runs once for each way the kit is mounted.

in_project() {
  build_project "$1"
  "$2"
}

each_mounting() {
  local description="$1" case="$2" mounting
  for mounting in sub-repository plain-folder; do
    bats_test_function --description "$description, kit as $mounting" -- in_project "$mounting" "$case"
  done
}

sub_repository_pushed() {
  push_main mods/one
  [ "$status" -eq 0 ]
  pushed "$module" "$module_remote" trunk
  said="$(push_folder_note "$module" trunk)"
  [ "$output" = "$said" ]
}
each_mounting "a sub-repository the committed .gitmodules names has its default branch pushed, the line naming its folder" sub_repository_pushed

# The committed .gitmodules records the sub-repository's url as the one given,
# relative to the project's origin, which lies beside the others.
record_relative_url() {
  git -C "$project" config -f .gitmodules submodule.mods/one.url "$1"
  git -C "$project" commit --quiet -am "mods/one by a relative url"
}

relative_url_pushed() {
  record_relative_url ../one-remote.git
  push_main mods/one
  [ "$status" -eq 0 ]
  pushed "$module" "$module_remote" trunk
}
each_mounting "a sub-repository the committed .gitmodules records by a relative url has its default branch pushed" relative_url_pushed

relative_url_elsewhere() {
  record_relative_url ../elsewhere-remote.git
  push_main mods/one
  refused_saying push_push_url_not_origin_note
}
each_mounting "a relative url that resolves to a url other than the sub-repository's origin is refused" relative_url_elsewhere

relative_url_project_origin_not_one() {
  record_relative_url ../one-remote.git
  git -C "$project" config --add remote.origin.url ""
  push_main mods/one
  refused_saying push_relative_url_unresolved_note
}
each_mounting "a relative url is refused where the project's origin is not exactly one url" relative_url_project_origin_not_one

project_pushed() {
  push_main .
  [ "$status" -eq 0 ]
  pushed "$project" "$project_remote" main
  unchanged "$module_remote"
}
each_mounting "the project has its default branch pushed to its origin" project_pushed

project_found_from_kit() {
  repository_ahead_of_origin "$BATS_TEST_TMPDIR/other" main "$elsewhere_remote"
  git -C "$elsewhere_remote" for-each-ref >"$elsewhere_remote.refs"
  cd "$BATS_TEST_TMPDIR/other" || return
  push_main .
  [ "$status" -eq 0 ]
  pushed "$project" "$project_remote" main
  unchanged "$elsewhere_remote"
}
each_mounting "run from inside another repository, the project around the kit is pushed and the other is not" project_found_from_kit

inherited_git_dir_cleared() {
  repository_ahead_of_origin "$BATS_TEST_TMPDIR/other" trunk "$elsewhere_remote"
  git -C "$elsewhere_remote" for-each-ref >"$elsewhere_remote.refs"
  run --separate-stderr env GIT_DIR="$BATS_TEST_TMPDIR/other/.git" "$script" mods/one
  [ "$status" -eq 0 ]
  pushed "$module" "$module_remote" trunk
  unchanged "$elsewhere_remote"
}
each_mounting "an inherited GIT_DIR naming another repository is cleared, and the sub-repository is pushed" inherited_git_dir_cleared

push_mapping_ignored() {
  git -C "$module" config remote.origin.push refs/heads/trunk:refs/heads/other
  push_main mods/one
  [ "$status" -eq 0 ]
  pushed "$module" "$module_remote" trunk
  other="$(git -C "$module_remote" for-each-ref refs/heads/other)"
  [ -z "$other" ]
}
each_mounting "a push mapping in the repository's config does not send the branch to another branch" push_mapping_ignored

no_argument() {
  push_main
  refused_saying push_usage_note
}
each_mounting "no argument is refused" no_argument

two_arguments() {
  push_main mods/one mods/one
  refused_saying push_usage_note
}
each_mounting "two arguments are refused" two_arguments

option_shaped() {
  repository_with_origin "$project/--mirror" trunk "$module_remote"
  printf '[submodule "dashed"]\n\tpath = --mirror\n\turl = %s\n' "$module_remote" >>"$project/.gitmodules"
  git -C "$project" commit --quiet -am "dashed sub-repository"
  push_main --mirror
  refused_saying push_path_option_shaped_note
}
each_mounting "an option-shaped argument is refused, even where the committed .gitmodules names it" option_shaped

path_not_named() {
  repository_with_origin "$project/mods/other" trunk "$module_remote"
  push_main mods/other
  refused_saying push_path_not_sub_repository_note
}
each_mounting "a path the committed .gitmodules does not name is refused" path_not_named

path_named_uncommitted() {
  repository_with_origin "$project/mods/two" trunk "$module_remote"
  printf '[submodule "mods/two"]\n\tpath = mods/two\n\turl = %s\n' "$module_remote" >>"$project/.gitmodules"
  push_main mods/two
  refused_saying push_path_not_sub_repository_note
}
each_mounting "a path only the working-tree .gitmodules names is refused" path_named_uncommitted

gitmodules_unreadable() {
  printf '[submodule "broken"\n\tpath = broken\n' >>"$project/.gitmodules"
  git -C "$project" commit --quiet -am "a .gitmodules git cannot read past its first entries"
  push_main mods/one
  refused_saying push_path_not_sub_repository_note
}
each_mounting "a committed .gitmodules git fails to read is refused, though it names the path before the line git cannot read" gitmodules_unreadable

path_named_twice() {
  printf '[submodule "again"]\n\tpath = mods/one\n\turl = %s\n' "$module_remote" >>"$project/.gitmodules"
  git -C "$project" commit --quiet -am "mods/one named twice"
  push_main mods/one
  refused_saying push_path_not_sub_repository_note
}
each_mounting "a path the committed .gitmodules names twice is refused, even with the same url" path_named_twice

committed_url_line_break() {
  printf '[submodule "mods/one"]\n\tpath = mods/one\n\turl = "%s\\n"\n' "$module_remote" >"$project/.gitmodules"
  git -C "$project" commit --quiet -am "a url ending in a line break"
  push_main mods/one
  refused_saying push_path_not_sub_repository_note
}
each_mounting "a committed url that ends in a line break is refused, though the origin url is the same without it" committed_url_line_break

committed_path_line_break() {
  repository_with_origin "$project/mods/one"$'\n' trunk "$module_remote"
  printf '[submodule "mods/one"]\n\tpath = "mods/one\\n"\n\turl = %s\n' "$module_remote" >"$project/.gitmodules"
  git -C "$project" commit --quiet -am "a path ending in a line break"
  push_main "mods/one"$'\n'
  refused_saying push_path_not_sub_repository_note
}
each_mounting "a committed path that ends in a line break is refused, though a repository stands there" committed_path_line_break

no_own_repository() {
  # Named with the project's own url, so git reading the project's config
  # from the folder would find the url it expects.
  mkdir -p "$project/mods/empty"
  printf '[submodule "mods/empty"]\n\tpath = mods/empty\n\turl = %s\n' "$project_remote" >>"$project/.gitmodules"
  git -C "$project" commit --quiet -am "a sub-repository nobody cloned"
  push_main mods/empty
  refused_saying push_not_own_repository_note
}
each_mounting "a path the committed .gitmodules names, where no repository of its own stands, is refused" no_own_repository

origin_elsewhere() {
  git -C "$module" remote set-url origin "$elsewhere_remote"
  push_main mods/one
  refused_saying push_push_url_not_origin_note
}
each_mounting "an origin url other than the recorded one is refused" origin_elsewhere

credential_unshown() {
  git -C "$module" remote set-url origin "https://someone:s3cret@example.invalid/one.git"
  push_main mods/one
  refused_saying push_push_url_not_origin_note
  [[ "$stderr" != *s3cret* ]]
}
each_mounting "a refusal never shows the origin url, which may carry a credential" credential_unshown

push_url_own() {
  git -C "$module" config remote.origin.pushurl "$elsewhere_remote"
  push_main mods/one
  refused_saying push_push_url_not_origin_note
}
each_mounting "an origin with a push url of its own is refused" push_url_own

inherited_instead_of() {
  git config --global "url.$elsewhere_remote.insteadOf" "$module_remote"
  push_main mods/one
  refused_saying push_push_url_not_origin_note
}
each_mounting "an inherited insteadOf that rewrites the origin is refused" inherited_instead_of

push_instead_of() {
  git -C "$project" config "url.$elsewhere_remote.pushInsteadOf" "$project_remote"
  push_main .
  refused_saying push_push_url_not_origin_note
}
each_mounting "a pushInsteadOf that rewrites the project's origin is refused" push_instead_of

fetch_rewritten() {
  # The push url rewritten to itself, so only a read of origin goes elsewhere,
  # where another server would name the branch.
  git -C "$elsewhere_remote" symbolic-ref HEAD refs/heads/other
  git -C "$module" config "url.$elsewhere_remote.insteadOf" "$module_remote"
  git -C "$module" config "url.$module_remote.pushInsteadOf" "$module_remote"
  push_main mods/one
  refused_saying push_fetch_url_not_origin_note
}
each_mounting "an insteadOf that sends only a read of origin elsewhere is refused" fetch_rewritten

cleared_list_rewritten() {
  git -C "$module" config --add remote.origin.url ""
  git config --global "url.$elsewhere_remote.insteadOf" origin
  push_main mods/one
  refused_saying push_push_url_not_origin_note
}
each_mounting "a cleared url list, the word origin then rewritten by an insteadOf, is refused" cleared_list_rewritten

cleared_list_remotes_file() {
  git -C "$module" config --add remote.origin.url ""
  mkdir -p "$module/.git/remotes"
  printf 'URL: %s\nURL: %s\n' "$module_remote" "$elsewhere_remote" >"$module/.git/remotes/origin"
  push_main mods/one
  refused_saying push_push_url_not_origin_note
}
each_mounting "a cleared url list falling back to a legacy remotes file naming the recorded url and a second one is refused" cleared_list_remotes_file

origin_url_line_break() {
  git -C "$module" remote set-url origin "$module_remote"$'\n'
  push_main mods/one
  refused_saying push_push_url_not_origin_note
}
each_mounting "an origin url that is the recorded one with a line break after it is refused" origin_url_line_break

project_second_empty_url() {
  git -C "$project" config --add remote.origin.url ""
  mkdir -p "$project/.git/remotes"
  printf 'URL: %s\n' "$project_remote" >"$project/.git/remotes/origin"
  push_main .
  refused_saying push_origin_not_one_url_note
}
each_mounting "a project whose origin holds a second, empty url is refused, though a legacy remotes file names the first" project_second_empty_url

push_url_read_fails() {
  mkdir -p "$BATS_TEST_TMPDIR/fakebin"
  # A git that prints where the push would go, then fails, as only that read does.
  real_git="$(command -v git)"
  printf '#!/usr/bin/env bash\ncase " $* " in *" remote get-url "*) %q "$@"; exit 128 ;; esac\nexec %q "$@"\n' "$real_git" "$real_git" >"$BATS_TEST_TMPDIR/fakebin/git"
  chmod +x "$BATS_TEST_TMPDIR/fakebin/git"
  PATH="$BATS_TEST_TMPDIR/fakebin:$PATH" push_main mods/one
  refused_saying push_push_url_unreadable_note
}
each_mounting "where a push to origin would go is refused when git fails to read it, though it printed the recorded url" push_url_read_fails

on_main_not_default() {
  git -C "$module" switch --quiet -c main
  push_main mods/one
  refused_saying push_not_on_default_branch_note
}
each_mounting "a repository on main, where its origin's default branch is trunk, is refused" on_main_not_default

on_no_branch() {
  git -C "$module" switch --quiet --detach
  push_main mods/one
  refused_saying push_not_on_branch_note
}
each_mounting "a repository on no branch is refused" on_no_branch

origin_names_no_branch() {
  git -C "$module_remote" symbolic-ref HEAD refs/heads/gone
  push_main mods/one
  refused_saying push_default_branch_unreadable_note
}
each_mounting "an origin whose default branch names no branch it holds is refused" origin_names_no_branch

origin_unreachable() {
  mv "$module_remote" "$BATS_TEST_TMPDIR/away.git"
  push_main mods/one
  mv "$BATS_TEST_TMPDIR/away.git" "$module_remote"
  refused_saying push_default_branch_unreadable_note
}
each_mounting "an origin that cannot be read is refused" origin_unreachable

# --- Where no project stands around the kit.

# A refusal saying the kit lies in no project, nothing on stdout.
refused_unfound() {
  local reason expected
  reason="$(push_project_not_found_note)"
  expected="$(version_control_refused_note "$VERSION_CONTROL_PUSH_NAME" "$reason")"
  [ "$status" -eq 1 ]
  [ "$stderr" = "$expected" ]
  [ -z "$output" ]
}

@test "a kit cloned loose, with no project around it, is refused" {
  git init --quiet -b main "$BATS_TEST_TMPDIR/loose"
  lay_kit "$BATS_TEST_TMPDIR/loose"
  git -C "$BATS_TEST_TMPDIR/loose" add version-control
  git -C "$BATS_TEST_TMPDIR/loose" commit --quiet -m "kit"
  run --separate-stderr "$BATS_TEST_TMPDIR/loose/version-control/bin/push-main.sh" .
  refused_unfound
}

@test "a kit in no repository at all is refused" {
  lay_kit "$BATS_TEST_TMPDIR/bare-kit"
  run --separate-stderr "$BATS_TEST_TMPDIR/bare-kit/version-control/bin/push-main.sh" .
  refused_unfound
}

# --- The library's push, handed the commit a caller checked.

library_push() {
  . "$part/lib/stopping.sh"
  . "$part/lib/git-variables.sh"
  . "$part/lib/repository.sh"
  . "$part/lib/committed-modules.sh"
  . "$part/lib/relative-urls.sh"
  . "$part/lib/origin.sh"
  . "$part/lib/push.sh"
  run --separate-stderr push_default_branch "$project" . "$@"
}

@test "a commit handed in on the default branch is pushed, not the branch's later tip" {
  build_project sub-repository
  checked="$(git -C "$project" rev-parse HEAD)"
  git -C "$project" commit --quiet --allow-empty -m "landed while the caller checked"
  library_push "$checked"
  [ "$status" -eq 0 ]
  on_origin="$(git -C "$project_remote" rev-parse refs/heads/main)"
  [ "$on_origin" = "$checked" ]
}

@test "a commit handed in that is not on the default branch is refused" {
  build_project sub-repository
  stray="$(git -C "$project" commit-tree -m "on no branch" "HEAD^{tree}")"
  library_push "$stray"
  refused_saying push_commit_not_on_branch_note
}

@test "a commit handed in as anything but a full id is refused" {
  build_project sub-repository
  library_push HEAD
  refused_saying push_commit_not_on_branch_note
}
