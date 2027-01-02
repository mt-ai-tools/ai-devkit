# shellcheck shell=bash
# The commits and stashes a copy's repositories hold that their origins lack.
# A repository knows its origin's default branch only as the make's last fetch
# noted it, and a push from the copy moves that note: a note gone stale counts
# a commit pushed since as not pushed, which keeps work rather than losing it.
# Expects the copy repository library sourced.
#
# Each check takes a repository and ends 0 where it holds such work, 1 where
# it holds none, and 2 where it cannot be read.

. "$(dirname "${BASH_SOURCE[0]}")/../../lib/readers/command-records.sh"

# Whether the tips given hold a commit the origin's default branch lacks.
# Takes the repository, then the tips, each of which may carry a ^ to leave
# its commits out.
holds_commits_not_pushed() {
  local repo="$1" branch count
  shift
  branch="$(read_noted_default_branch "$repo")" || return 2
  count="$(git --no-optional-locks -C "$repo" rev-list --count "$@" "^refs/remotes/origin/$branch" -- 2>/dev/null)" || return 2
  [ "$count" -ne 0 ]
}

# The local branch named for the origin's default, where the repository has
# one, as a full ref; nothing where it has none, as a sub-repository at its
# pin. Status 1 where the repository cannot be read.
read_local_default_branch() {
  local repo="$1" branch
  branch="$(read_noted_default_branch "$repo")" || return 1
  if git --no-optional-locks -C "$repo" rev-parse --verify --quiet "refs/heads/$branch" >/dev/null; then
    printf 'refs/heads/%s\n' "$branch"
  fi
}

# Commits on the default branch or on what is checked out: a refresh puts the
# default branch back at the origin's and checks it out, so those are lost
# with it.
holds_checked_out_commits() {
  local repo="$1" local_branch
  local -a tips=(HEAD)
  local_branch="$(read_local_default_branch "$repo")" || return 2
  [ -z "$local_branch" ] || tips+=("$local_branch")
  holds_commits_not_pushed "$repo" "${tips[@]}"
}

# Commits that only another local branch holds: a refresh leaves those, and a
# removal loses them.
holds_other_branch_commits() {
  local repo="$1" local_branch
  local -a tips=() kept=(^HEAD)
  read_command_records tips $'\n' git --no-optional-locks -C "$repo" for-each-ref --format='%(refname)' refs/heads/ 2>/dev/null || return 2
  [ "${#tips[@]}" -gt 0 ] || return 1
  local_branch="$(read_local_default_branch "$repo")" || return 2
  [ -z "$local_branch" ] || kept+=("^$local_branch")
  holds_commits_not_pushed "$repo" "${tips[@]}" "${kept[@]}"
}

holds_stash() {
  local stash
  stash="$(git --no-optional-locks -C "$1" for-each-ref --count=1 refs/stash 2>/dev/null)" || return 2
  [ -n "$stash" ]
}

# The repositories of the copy the check named holds work in, as paths from
# the copy's root, one per line. Takes the check, the copy, and its
# repositories one per line, as read_copy_repositories prints them. Status 1,
# printing nothing, where any cannot be read.
read_repositories_holding() {
  local check="$1" copy="$2" repos="$3" repo out="" held
  while IFS= read -r repo; do
    held=0
    "$check" "$copy/$repo" || held=$?
    case "$held" in
      0) out+="$repo"$'\n' ;;
      1) ;;
      *) return 1 ;;
    esac
  done <<<"$repos"
  printf '%s' "$out"
}
