#!/usr/bin/env bash
# The organizer's commits: every path of the briefs folder that carries the
# name of a brief an action names, committed whole as it stands, in the
# project's repository, and nothing else. It commits through the
# version-control part's commit of named paths, and never pushes. Sourced,
# never executed.
. "$(dirname "${BASH_SOURCE[0]}")/../../lib/readers/git-variables.sh"
. "$(dirname "${BASH_SOURCE[0]}")/../../version-control/lib/repository.sh"
. "$(dirname "${BASH_SOURCE[0]}")/../../version-control/lib/committed-modules.sh"
. "$(dirname "${BASH_SOURCE[0]}")/../../version-control/lib/copy-left-out.sh"
. "$(dirname "${BASH_SOURCE[0]}")/../../version-control/lib/commit-paths.sh"
. "$(dirname "${BASH_SOURCE[0]}")/levels.sh"
. "$(dirname "${BASH_SOURCE[0]}")/words.sh"

# --- Transforms.

# The paths that carry the name given, from the project's root, in the briefs
# folder given as a path from that root, empty where the folder is the root
# itself: one in each level, and one directly in the folder, for a brief that
# lies in no level. So a brief moved to another level, or removed, is
# committed at both of its paths. A path that neither the commit checked out
# nor the working tree holds is left out by the commit itself.
list_name_paths() {
  local within="$1" name="$2" level
  for level in "${BRIEF_LEVEL_NAMES[@]}"; do
    printf '%s%s/%s.md\n' "${within:+$within/}" "$level" "$name"
  done
  printf '%s%s.md\n' "${within:+$within/}" "$name"
}

# --- Reads.

# The briefs folder as a path from the project's root, each by where it really
# lies, links resolved; nothing where the folder is the root. Status 1 where
# the folder lies outside the root, and 2 where either cannot be resolved.
find_plans_within() {
  local plans="$1" root="$2" real_plans real_root
  real_plans="$(cd -- "$plans" 2>/dev/null && pwd -P)" || return 2
  real_root="$(cd -- "$root" 2>/dev/null && pwd -P)" || return 2
  [ "$real_plans" != "$real_root" ] || return 0
  [[ "$real_plans" == "$real_root"/* ]] || return 1
  printf '%s\n' "${real_plans#"$real_root"/}"
}

# --- Writes.

# Commits every path that carries one of the names given, under the subject
# given, in the repository at the project's root, and prints nothing on
# stdout. Takes the briefs folder, the root, the subject, then the names.
#
# Nothing to commit is status 0, said nowhere. A path git ignores, or a
# briefs folder outside the project's repository, is not committed, said on
# stderr, status 0: what the action wrote stands, and the project chose not to
# keep it in version control. A commit that fails, another process holding
# git's own lock among the causes, is said on stderr, status 1: what the
# action wrote stands on disk, and the next action that names the brief
# commits it.
commit_brief_names() {
  local plans="$1" root="$2" subject="$3" within status=0 name names listed
  local -a paths=() name_paths=()
  shift 3
  names="$(IFS=,; printf '%s' "$*")"
  names="${names//,/, }"
  within="$(find_plans_within "$plans" "$root")" || status=$?
  case "$status" in
    0) ;;
    1) commit_outside_note "$names" >&2; return 0 ;;
    *) commit_failed_note "$names" >&2; return 1 ;;
  esac
  for name in "$@"; do
    listed="$(list_name_paths "$within" "$name")"
    mapfile -t name_paths <<<"$listed"
    paths+=("${name_paths[@]}")
  done
  commit_named_paths "$root" "$subject" "${paths[@]}" >/dev/null || status=$?
  case "$status" in
    0 | "$COMMIT_PATHS_UNCHANGED") return 0 ;;
    "$COMMIT_PATHS_IGNORED") commit_ignored_note "$names" >&2; return 0 ;;
    "$COMMIT_PATHS_LOCKED") commit_git_locked_note "$names" >&2; return 1 ;;
  esac
  commit_failed_note "$names" >&2
  return 1
}
