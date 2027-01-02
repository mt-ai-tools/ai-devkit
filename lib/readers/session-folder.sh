#!/usr/bin/env bash
# The folder a session works in, found from the folder a command is called
# from: the project itself, or the session's own copy of it. Sourced, never
# executed.

. "$(dirname "${BASH_SOURCE[0]}")/real-paths.sh"
. "$(dirname "${BASH_SOURCE[0]}")/session-copies.sh"

# --- The words a refusal hands the operator, in one place, so the suite
# asserts the wiring rather than the wording.

session_folder_refused_note() {
  printf '%s is neither the project nor a copy of it made for session %s.\n' "$1" "$2"
}

# --- Reads: they look at the world and change nothing.

# The copy that lies directly in the session copies' folder given and holds
# the path given, where its record names the project and the id. Takes the
# folder, the path from it and the project, each real, then the id. Status 1,
# printing nothing, for any other folder.
#
# Only the copy's own record decides: a record beside a folder inside the
# copy, a sub-repository's among them, is never read. A session's shell
# writes the inside of its own copy, and no record in the session copies'
# folder.
find_session_copy_holding() {
  local folder="$1" below="$2" project="$3" id="$4" copy text
  copy="$folder/${below%%/*}"
  text="$(read_project_copy_record "$copy" "$project")" || return 1
  copy_record_holds "$text" "$id" || return 1
  printf '%s\n' "$copy"
}

# The folder a session works in, by the real path of the folder a command is
# called from: the project, for a call from inside it and outside the pool;
# the session's copy, for a call from inside a copy in the pool's folder for
# session copies whose record names the project and the id. Takes the call's
# folder, the project, the pool's absolute path and the session's id. Refused
# with words on stderr and status 1 for any other folder.
#
# Everything else in the pool is refused, a clean copy and a record written
# by hand in the clean copies' folder among them: a clean copy is named for
# its holder, which may be a session's id, and its record names the project.
# A folder outside the project and the pool is refused. Whatever this hands
# out, a command that writes for the session writes into.
find_session_folder() {
  local called="$1" project="$2" pool="$3" id="$4" real copies below
  if [[ "$pool" != /* ]] ||
    ! real="$(realpath -e -- "$called" 2>/dev/null)" ||
    ! project="$(realpath -e -- "$project" 2>/dev/null)" ||
    ! pool="$(realpath -m -- "$pool")"; then
    session_folder_refused_note "$called" "$id" >&2
    return 1
  fi
  copies="$(session_copies_folder "$pool")"
  if below="$(to_path_below "$copies" "$real")"; then
    find_session_copy_holding "$copies" "$below" "$project" "$id" && return 0
  elif ! is_at_or_below "$pool" "$real" && is_at_or_below "$project" "$real"; then
    printf '%s\n' "$project"
    return 0
  fi
  session_folder_refused_note "$called" "$id" >&2
  return 1
}
