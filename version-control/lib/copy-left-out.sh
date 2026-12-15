# shellcheck shell=bash
# The paths a copy leaves out of its project, by git's own sparse checkout: git
# then checks none of them out, and refuses to add one in the copy. Expects
# the words and copy steps libraries sourced.

# Whether the path may be left out: a path from the project's root that stays
# inside it, and could not be read as an option or as two patterns. A
# trailing / is allowed, and then names a folder only.
is_left_out_path() {
  local path="$1" part
  local -a parts=()
  [ -n "$path" ] || return 1
  [[ "$path" != /* && "$path" != -* && "$path" != *$'\n'* ]] || return 1
  IFS=/ read -ra parts <<<"${path%/}"
  [ "${#parts[@]}" -gt 0 ] || return 1
  for part in "${parts[@]}"; do
    [ -n "$part" ] && [ "$part" != . ] && [ "$part" != .. ] || return 1
  done
}

# The sparse checkout's pattern that leaves the path out, anchored at the
# project's root, with every character a pattern reads as a wildcard, an escape
# or trailing room taken as itself. Expects a path is_left_out_path takes.
to_left_out_pattern() {
  local path="$1"
  path="${path//\\/\\\\}"
  path="${path//\*/\\*}"
  path="${path//\?/\\?}"
  path="${path//\[/\\[}"
  path="${path// /\\ }"
  printf '!/%s\n' "$path"
}

# Sets the patterns, read from stdin, as the repository's whole sparse
# checkout. git's default cone mode takes folders to keep, never paths to
# leave out, so the patterns are read in its other mode, as ignore patterns.
set_sparse_patterns() {
  git -C "$1" sparse-checkout set --no-cone --stdin
}

# Leaves the paths given out of the repository, and only them, whatever an
# earlier make left out; with none given, the whole tree is checked out. Takes
# the log, the repository and its subject, then the paths. Set before the
# checkout, which then writes no file that is left out.
leave_out_paths() {
  local log="$1" repo="$2" what="$3" path patterns
  shift 3
  if [ "$#" -eq 0 ]; then
    run_copy_step "$log" copy_leave_out_step_log "$what" -- git -C "$repo" sparse-checkout disable
    return 0
  fi
  patterns='/*'$'\n'
  for path in "$@"; do
    is_left_out_path "$path" || fail_copy "$log" copy_left_out_path_bad_note
    patterns+="$(to_left_out_pattern "$path")"$'\n'
  done
  run_copy_step "$log" copy_leave_out_step_log "$what" -- set_sparse_patterns "$repo" <<<"$patterns"
}
