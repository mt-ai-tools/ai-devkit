#!/usr/bin/env bash
# A session's copies of the project: the pool's folder that holds them, a
# session's copy told from any other folder by its record, and the ids a
# session goes by. Sourced, never executed.
#
# The folder's name is set here, beside the record's reader, so the part that
# makes a session's copies and every part that tells one from another folder
# read one name, and none of them names another part.

. "$(dirname "${BASH_SOURCE[0]}")/copy-record.sh"

# The pool's folder for session copies. No copy of another kind lies in it.
SESSION_COPIES_KIND="session"

# --- Transforms: values in, values out.

# The pool's folder for session copies, from the pool's path.
session_copies_folder() {
  printf '%s/%s\n' "${1%/}" "$SESSION_COPIES_KIND"
}

# --- Reads: they look at the world and change nothing.

# The record of the folder given, where that record names the project given,
# both judged by their real paths. Status 1, printing nothing, where no whole
# record lies beside the folder or it names another project.
read_project_copy_record() {
  local copy="$1" project="$2" text recorded
  text="$(read_copy_record "$copy")" || return 1
  recorded="$(copy_record_project "$text")"
  recorded="$(realpath -m -- "$recorded")" || return 1
  [ "$recorded" = "$project" ] || return 1
  printf '%s\n' "$text"
}

# The ids the session goes by: every id in the record of the project's
# session copy whose record holds the id given, in the record's order; the id
# given alone where no such copy stands. Takes the project, the pool's
# absolute path and the id. Status 1, printing nothing, for a pool given as a
# relative path or a project that does not stand.
#
# Only the session copies' folder is read. A clean copy is named for its
# holder, which may be a session's id, and its record names the project; a
# session's shell writes the clean copies' folder, a record there included,
# and no record in the session copies' folder. So only there does a record
# tie two ids to one session.
#
# A record that cannot be read ties no id: the session then goes by the id
# given alone, as a session with no copy does.
list_session_ids() {
  local project="$1" pool="$2" id="$3" folder copy text
  [[ "$pool" == /* ]] || return 1
  project="$(realpath -e -- "$project")" || return 1
  folder="$(session_copies_folder "$pool")"
  for copy in "$folder"/*; do
    [ -d "$copy" ] || continue
    text="$(read_project_copy_record "$copy" "$project")" || continue
    copy_record_holds "$text" "$id" || continue
    copy_record_holders "$text"
    return 0
  done
  printf '%s\n' "$id"
}
