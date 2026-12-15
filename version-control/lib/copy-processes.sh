# shellcheck shell=bash
# Whether a process works inside a copy: one whose working folder lies in it.
# Read from Linux's process table, as the asking program is, whose library
# names where that table lies and is expected sourced.

# Status 0 where a process works inside the folder given, 1 where none does,
# and 2 where the process table cannot be read, so a caller fails closed.
# Takes an absolute path with no link in it, as the kernel names a working
# folder.
#
# One walk of the table by find, rather than a read of each process's link by
# bash: that forked once for each of several hundred processes, about half a
# second, against a few hundredths. find's status is not read: it fails for
# each process of another user, whose working folder it may not read, and for
# each process that ends during the walk. Neither can be told from the other,
# and a process of another user works in this user's copy only by leave this
# user gave.
is_process_inside() {
  local folder="$1" cwd
  [ -d "$ASKING_PROGRAM_PROCESSES" ] || return 2
  while IFS= read -r -d '' cwd; do
    if [ "$cwd" = "$folder" ] || [[ "$cwd" == "$folder"/* ]]; then
      return 0
    fi
  done < <(find "$ASKING_PROGRAM_PROCESSES" -mindepth 2 -maxdepth 2 -path "$ASKING_PROGRAM_PROCESSES/[0-9]*/cwd" -printf '%l\0' 2>/dev/null || true)
  return 1
}
