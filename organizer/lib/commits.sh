#!/usr/bin/env bash
# The organizer's commits: the shared records an action names, each committed
# whole as it stands, in the project's repository, and nothing else. A record
# is a path of the briefs folder that carries the name of a brief, a file of
# a collection's folder, the conventions or the guidance, or the config file.
# It commits through the version-control part's commit of named paths, and
# never pushes. Sourced, never executed.
. "$(dirname "${BASH_SOURCE[0]}")/../../lib/readers/git-variables.sh"
. "$(dirname "${BASH_SOURCE[0]}")/../../lib/readers/config.sh"
. "$(dirname "${BASH_SOURCE[0]}")/../../version-control/lib/repository.sh"
. "$(dirname "${BASH_SOURCE[0]}")/../../version-control/lib/committed-modules.sh"
. "$(dirname "${BASH_SOURCE[0]}")/../../version-control/lib/copy-left-out.sh"
. "$(dirname "${BASH_SOURCE[0]}")/../../version-control/lib/commit-paths.sh"
. "$(dirname "${BASH_SOURCE[0]}")/levels.sh"
. "$(dirname "${BASH_SOURCE[0]}")/words.sh"

# The status of a commit that found nothing changed in the paths given. Set
# apart from a failure's 1, so the actions that only commit can say so, and
# the actions that write can let it pass.
ORGANIZER_COMMIT_UNCHANGED=2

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

# The names given, joined as a commit's subject and the organizer's words name
# several records.
format_record_names() {
  local names
  names="$(IFS=,; printf '%s' "$*")"
  printf '%s\n' "${names//,/, }"
}

# --- Reads.

# The folder given as a path from the project's root, each by where it really
# lies, links resolved; nothing where the folder is the root. Status 1 where
# the folder lies outside the root, and 2 where either cannot be resolved.
find_folder_within() {
  local folder="$1" root="$2" real_folder real_root
  real_folder="$(cd -- "$folder" 2>/dev/null && pwd -P)" || return 2
  real_root="$(cd -- "$root" 2>/dev/null && pwd -P)" || return 2
  [ "$real_folder" != "$real_root" ] || return 0
  [[ "$real_folder" == "$real_root"/* ]] || return 1
  printf '%s\n' "${real_folder#"$real_root"/}"
}

# True if git tracks any of the paths given, from the root of the repository
# given, in its index or in the commit checked out: a file removed and not yet
# committed is still tracked. A list that cannot be read is no answer, and
# reads as untracked.
is_tracked_path() (
  local root="$1" known
  shift
  clear_inherited_git_variables || exit 1
  known="$(GIT_LITERAL_PATHSPECS=1 git -C "$root" ls-files --with-tree=HEAD -- "$@" 2>/dev/null)" || exit 1
  [ -n "$known" ]
)

# True if a brief by the name given stands in the briefs folder, in a level
# or in none, or git tracks one there. The name must already have passed
# is_brief_name.
is_kept_brief_name() {
  local plans="$1" root="$2" name="$3" within status=0 level path listed
  local -a paths=()
  for level in "${BRIEF_LEVEL_NAMES[@]}" ""; do
    path="$plans/${level:+$level/}$name.md"
    [ ! -e "$path" ] && [ ! -L "$path" ] || return 0
  done
  within="$(find_folder_within "$plans" "$root")" || status=$?
  [ "$status" -eq 0 ] || return 1
  listed="$(list_name_paths "$within" "$name")"
  mapfile -t paths <<<"$listed"
  is_tracked_path "$root" "${paths[@]}"
}

# True if an entry by the name given stands as a plain file in the
# collection's folder given, or nothing stands at its path and git tracks a
# file there. The name must already have passed is_plain_file_name. A link
# is refused, wherever it leads: git would commit the link itself, and one
# leading out of the folder would pass another file for an entry's.
is_kept_entry_name() {
  local folder="$1" root="$2" name="$3" file within status=0
  file="$folder/$name.md"
  [ ! -L "$file" ] || return 1
  [ ! -f "$file" ] || return 0
  [ ! -e "$file" ] || return 1
  within="$(find_folder_within "$folder" "$root")" || status=$?
  [ "$status" -eq 0 ] || return 1
  is_tracked_path "$root" "${within:+$within/}$name.md"
}

# --- Writes.

# Commits the paths given, from the project's root, under the subject given,
# and prints nothing on stdout. Takes the root, the subject, the names the
# words name the records by, then the paths.
#
# Nothing to commit is ORGANIZER_COMMIT_UNCHANGED, said nowhere. A path git
# ignores is not committed, said on stderr, status 0: what stands on disk
# stays, and the project chose not to keep it in version control. A commit
# that fails, another process holding git's own lock among the causes, is
# said on stderr, status 1: what stands on disk stays, and the next action
# that names it commits it.
commit_record_paths() {
  local root="$1" subject="$2" names="$3" status=0
  shift 3
  commit_named_paths "$root" "$subject" "$@" >/dev/null || status=$?
  case "$status" in
    0) return 0 ;;
    "$COMMIT_PATHS_UNCHANGED") return "$ORGANIZER_COMMIT_UNCHANGED" ;;
    "$COMMIT_PATHS_IGNORED") commit_ignored_note "$names" >&2; return 0 ;;
    "$COMMIT_PATHS_LOCKED") commit_git_locked_note "$names" >&2; return 1 ;;
  esac
  commit_failed_note "$names" >&2
  return 1
}

# Commits every path that carries one of the names given, as
# commit_record_paths does. Takes the briefs folder, the root, the subject,
# then the names. A briefs folder outside the project's repository is not
# committed, said on stderr, status 0, as a path git ignores.
commit_brief_paths() {
  local plans="$1" root="$2" subject="$3" within status=0 name names listed
  local -a paths=() name_paths=()
  shift 3
  names="$(format_record_names "$@")"
  within="$(find_folder_within "$plans" "$root")" || status=$?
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
  commit_record_paths "$root" "$subject" "$names" "${paths[@]}"
}

# As commit_brief_paths, with nothing to commit status 0: an action that wrote
# a brief may find it written as it stood.
commit_brief_names() {
  local status=0
  commit_brief_paths "$@" || status=$?
  [ "$status" -ne "$ORGANIZER_COMMIT_UNCHANGED" ] || return 0
  return "$status"
}

# Commits the files named of a collection, as commit_record_paths does. Takes
# the collection's folder, the folder's name, the root, the subject, then the
# names, each the name of a file directly in the folder, without its `.md`, and
# already judged by is_kept_entry_name. A collection's folder outside the
# project's repository is not committed, said on stderr, status 0.
commit_entry_paths() {
  local folder="$1" folder_name="$2" root="$3" subject="$4" within status=0 name names
  local -a paths=()
  shift 4
  names="$(format_record_names "$@")"
  within="$(find_folder_within "$folder" "$root")" || status=$?
  case "$status" in
    0) ;;
    1) commit_collection_outside_note "$names" "$folder_name" >&2; return 0 ;;
    *) commit_failed_note "$names" >&2; return 1 ;;
  esac
  for name in "$@"; do
    paths+=("${within:+$within/}$name.md")
  done
  commit_record_paths "$root" "$subject" "$names" "${paths[@]}"
}

# Commits the config file at the project's root, as commit_record_paths does.
commit_config_path() {
  commit_record_paths "$1" "$2" "$CONFIG_FILE_NAME" "$CONFIG_FILE_NAME"
}
