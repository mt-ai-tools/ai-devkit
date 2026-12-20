# shellcheck shell=bash
# A commit of the paths a caller names, in the one repository it names, and of
# nothing else: whatever else is staged or changed there stays as it was.
# Expects the repository, committed modules and copy left-out libraries
# sourced, and the kit's git variables reader.
#
# It takes no lock of the kit's: a caller that commits beside others holds
# one. Its statuses lie away from the lock runner's refusal, so a caller that
# runs it under the runner tells the two apart.
#
# git's own commit of named paths makes the commit: it commits what the
# working tree holds at those paths, takes git's lock on the repository's
# index, and leaves every other entry of the index as it stood. A commit from
# an index of its own, as GIT_INDEX_FILE allows, was passed over: the shared
# index still holds the old entries of the paths committed afterwards, and a
# reset of them that cannot get git's lock leaves the commit made and the
# index showing it undone.

COMMIT_PATHS_FAILED=1
# A path that is no path from the repository's root, that reaches outside the
# repository, through a link or into a sub-repository; a folder that is no
# repository of its own; no path; an empty message.
COMMIT_PATHS_REFUSED=2
# A path git ignores, which git would not commit. Nothing is committed, the
# other paths given included.
COMMIT_PATHS_IGNORED=3
COMMIT_PATHS_UNCHANGED=4
# Another process holds git's lock on the repository's index.
COMMIT_PATHS_LOCKED=5

# Whether the path, from the root of the repository whose real top is given,
# lies in that repository itself: the folders above it are real folders there,
# with no link among them, and none is a sub-repository. Expects a path
# is_left_out_path takes.
#
# This is the check that keeps a commit to the repository named: git follows
# no link above a path, but a folder that is a sub-repository, or a link to
# one, would have a caller's path judged by another repository.
lies_in_repository() {
  local repo="$1" top="$2" path="${3%/}" above="" folder real inner prefix part
  local -a parts=()
  [[ "$path" == */* ]] && above="${path%/*}"
  folder="$above"
  while [ -n "$folder" ]; do
    [ ! -L "$repo/$folder" ] || return 1
    [ ! -d "$repo/$folder" ] || break
    [ ! -e "$repo/$folder" ] || return 1
    if [[ "$folder" == */* ]]; then folder="${folder%/*}"; else folder=""; fi
  done
  real="$(cd -- "$repo/$folder" 2>/dev/null && pwd -P)" || return 1
  [ "$real" = "$top${folder:+/$folder}" ] || return 1
  # A repository checked out inside, whether or not the project pins it.
  inner="$(git -C "$real" rev-parse --show-toplevel 2>/dev/null)" || return 1
  [ "$inner" = "$top" ] || return 1
  # A pinned sub-repository that is not checked out is a plain folder on disk.
  [ -n "$above" ] || return 0
  IFS=/ read -ra parts <<<"$above"
  prefix=""
  for part in "${parts[@]}"; do
    prefix="${prefix:+$prefix/}$part"
    ! read_pinned_commit "$repo" "$prefix" >/dev/null || return 1
  done
}

# Commits the paths given, from the repository's root, in the repository
# given, under the message given, and prints the commit's full id. Takes the
# repository, the message, then the paths. A new file, a removed one, and both
# paths of a moved one are each committed as the working tree holds them.
#
# Status 0 for a commit made; otherwise one of the statuses above, with
# nothing committed and no file changed. git's own messages go to stderr as
# they come, for the caller to keep or drop.
#
# Runs in a subshell of its own, so the git variables it clears and the
# scratch index it removes at its end stay out of the caller's shell.
commit_named_paths() (
  local repo="$1" message="$2" top scratch tree head_tree path known lock
  local -a paths=() given=() ignored=() new=()
  shift 2
  clear_inherited_git_variables || exit "$COMMIT_PATHS_FAILED"
  # Every path is the name of a file or folder, never a pattern or a magic
  # pathspec a caller's text could widen.
  unset GIT_GLOB_PATHSPECS GIT_NOGLOB_PATHSPECS GIT_ICASE_PATHSPECS
  export GIT_LITERAL_PATHSPECS=1

  [ "$#" -gt 0 ] && [ -n "$message" ] || exit "$COMMIT_PATHS_REFUSED"
  is_own_repository "$repo" || exit "$COMMIT_PATHS_REFUSED"
  top="$(cd -- "$repo" && pwd -P)" || exit "$COMMIT_PATHS_FAILED"
  for path in "$@"; do
    is_left_out_path "$path" || exit "$COMMIT_PATHS_REFUSED"
    lies_in_repository "$repo" "$top" "$path" || exit "$COMMIT_PATHS_REFUSED"
  done
  paths=("$@")

  scratch="$(mktemp -d)" || exit "$COMMIT_PATHS_FAILED"
  # shellcheck disable=SC2064 # The folder is known now and never changes.
  trap "rm -rf -- '$scratch'" EXIT
  # The scratch index starts as the commit checked out, so what it reads as
  # changed or ignored is measured against that commit, never against what
  # another has staged in the shared index.
  GIT_INDEX_FILE="$scratch/index" git -C "$repo" read-tree HEAD || exit "$COMMIT_PATHS_FAILED"

  # shellcheck disable=SC2312 # The read's status is waited for below.
  mapfile -d '' ignored < <(GIT_INDEX_FILE="$scratch/index" git -C "$repo" ls-files -z --others --ignored --exclude-standard -- "${paths[@]}")
  wait "$!" || exit "$COMMIT_PATHS_FAILED"
  [ "${#ignored[@]}" -eq 0 ] || exit "$COMMIT_PATHS_IGNORED"

  # A path that the commit checked out lacks and the working tree lacks has
  # nothing to commit, and git would refuse it as matching no file.
  for path in "${paths[@]}"; do
    known="$(GIT_INDEX_FILE="$scratch/index" git -C "$repo" ls-files -- "$path")" || exit "$COMMIT_PATHS_FAILED"
    if [ -e "$repo/$path" ] || [ -L "$repo/$path" ] || [ -n "$known" ]; then
      given+=("$path")
    fi
  done
  [ "${#given[@]}" -gt 0 ] || exit "$COMMIT_PATHS_UNCHANGED"
  GIT_INDEX_FILE="$scratch/index" git -C "$repo" add --all -- "${given[@]}" || exit "$COMMIT_PATHS_FAILED"
  tree="$(GIT_INDEX_FILE="$scratch/index" git -C "$repo" write-tree)" || exit "$COMMIT_PATHS_FAILED"
  head_tree="$(git -C "$repo" rev-parse --verify --quiet 'HEAD^{tree}')" || exit "$COMMIT_PATHS_FAILED"
  [ "$tree" != "$head_tree" ] || exit "$COMMIT_PATHS_UNCHANGED"

  lock="$(git -C "$repo" rev-parse --absolute-git-dir)/index.lock" || exit "$COMMIT_PATHS_FAILED"
  [ ! -e "$lock" ] || exit "$COMMIT_PATHS_LOCKED"
  # git commits only paths its index or the commit checked out knows, so a new
  # file is first made known to the shared index, with no content staged.
  # shellcheck disable=SC2312 # The read's status is waited for below.
  mapfile -d '' new < <(git -C "$repo" ls-files -z --others --exclude-standard -- "${given[@]}")
  wait "$!" || exit "$COMMIT_PATHS_FAILED"
  if [ "${#new[@]}" -gt 0 ] && ! git -C "$repo" add --intent-to-add -- "${new[@]}"; then
    [ ! -e "$lock" ] || exit "$COMMIT_PATHS_LOCKED"
    exit "$COMMIT_PATHS_FAILED"
  fi
  if ! git -C "$repo" commit --quiet --only --message="$message" -- "${given[@]}"; then
    # The new files go back to being unknown, as they stood.
    [ "${#new[@]}" -eq 0 ] || git -C "$repo" rm --cached --quiet -- "${new[@]}" || true
    [ ! -e "$lock" ] || exit "$COMMIT_PATHS_LOCKED"
    exit "$COMMIT_PATHS_FAILED"
  fi
  # Read straight after the commit; a commit another makes in that instant,
  # by hand and outside the caller's lock, would be read instead.
  git -C "$repo" rev-parse --verify HEAD || exit "$COMMIT_PATHS_FAILED"
)
