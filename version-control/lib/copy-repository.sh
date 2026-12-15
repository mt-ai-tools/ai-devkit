# shellcheck shell=bash
# What a make or refresh does in each repository of a copy, the project and
# every sub-repository alike. Expects the words, copy steps and copy pushes
# libraries sourced.

# Points the repository's origin at the real one, and refuses its pushes.
# Takes the log, the repository, the url and the repository's subject.
point_copy_at_origin() {
  local log="$1" repo="$2" url="$3" what="$4"
  run_copy_step "$log" copy_point_origin_step_log "$what" -- git -C "$repo" remote set-url origin "$url"
  run_copy_step "$log" copy_refuse_pushes_step_log "$what" -- refuse_repository_pushes "$repo"
}

# Prints the branch that the make's last fetch noted as the origin's default.
# Status 1, printing nothing, where none is noted or the note names no branch
# git would take.
read_noted_default_branch() {
  local ref branch
  ref="$(git -C "$1" symbolic-ref --quiet refs/remotes/origin/HEAD 2>/dev/null)" || return 1
  branch="${ref#refs/remotes/origin/}"
  [ "$branch" != "$ref" ] && [ -n "$branch" ] || return 1
  git check-ref-format "refs/heads/$branch" || return 1
  printf '%s\n' "$branch"
}

# A clone's own branches are the disk's, which may hold work not pushed; a
# copy stands on what is pushed alone.
drop_local_branches() {
  local -
  set -o pipefail
  git -C "$1" for-each-ref --format='delete %(refname)' refs/heads/ | git -C "$1" update-ref --stdin
}

# On the branch rather than detached, as a working folder stands, so whatever
# reads the branch reads the same. Takes the log, the repository and its
# subject.
check_out_default_branch() {
  local log="$1" repo="$2" what="$3" branch
  branch="$(read_noted_default_branch "$repo")" || fail_copy "$log" copy_no_default_branch_note "$what"
  run_copy_step "$log" copy_check_out_branch_step_log "$what" -- \
    git -C "$repo" checkout --quiet --force -B "$branch" "refs/remotes/origin/$branch"
}

# Clears every untracked and changed file but those the patterns given match.
# Takes the log, the repository, its subject, then the patterns. -ff also
# removes a repository of its own left where the pushed state no longer pins a
# sub-repository; one the pushed state pins is tracked, and clean leaves it to
# its own refresh.
clear_working_tree() {
  local log="$1" repo="$2" what="$3" pattern
  local -a kept=()
  shift 3
  for pattern in "$@"; do
    kept+=(-e "$pattern")
  done
  run_copy_step "$log" copy_clear_step_log "$what" -- git -C "$repo" clean -ffdxq "${kept[@]}"
}
