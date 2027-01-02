#!/usr/bin/env bash
# Reading what a command prints into an array, with the command's own status,
# in one place. Sourced, never executed.
#
# The command runs in a process substitution, because mapfile reads from one.
# The shell that runs the command writes the command's status to a file in a
# temp folder of the helper's own. The status never goes down the stream: no
# marker in the stream can tell a status apart from a record the command
# printed.
# The helper does not wait on the substitution for its status. Bash 5.3, on a
# loaded host, at times answers that the substitution is no child of the
# shell, with status 127. The helper would then take a read that worked for
# one that failed.
# The helper does not read the command with a command substitution either. No
# variable holds a NUL. A command substitution also drops the trailing line
# breaks that tell an empty last line apart.

# Fills the array the caller names with the records the command prints.
# mapfile -t reads each record up to the delimiter and drops the delimiter.
# An empty delimiter stands for a NUL.
# The command shares the caller's stdin and stderr.
# A command read by any delimiter but a NUL must print no NUL. Bash drops
# such a NUL and gives no sign. mapfile reads a last record that holds only
# NULs as no record.
#
# The helper returns the command's own status.
# It returns 1 where no whole status reaches it. An example is a shell that
# runs the command and is killed before it writes the status.
read_command_records() {
  # The locals carry a prefix, so the caller's array name never meets one.
  local -n records_into="$1"
  local records_delimiter="$2" records_folder records_status
  shift 2
  records_folder="$(mktemp -d)" || return 1
  # shellcheck disable=SC2312 # The status comes through a file, never from a wait.
  mapfile -t -d "$records_delimiter" records_into < <(
    if "$@"; then records_status=0; else records_status=$?; fi
    # The write sends its own error nowhere. A command that closes the output
    # early lets the helper return before this write. The helper has removed
    # the folder by then, so the write fails. Its error would reach the
    # caller's stderr after the call is over. The command keeps the caller's
    # stderr: only the write is silenced.
    { printf '%s\n' "$records_status" > "$records_folder/status"; } 2>/dev/null
  )
  # mapfile reads to the end of the stream only after the shell that runs the
  # command closes its output. That shell writes the status before it exits,
  # so the status is whole by then.
  # A command that the shell runs itself can close that output early. A
  # function does, and so does a builtin such as eval. Then mapfile can end
  # before the status is written. The read then finds no status, or a status
  # without its line break, and the helper refuses with 1.
  { IFS= read -r records_status < "$records_folder/status"; } 2>/dev/null || records_status=
  # The helper removes the folder before any return, refusal included. A trap
  # would replace a trap the caller set.
  rm -rf -- "$records_folder"
  [[ "$records_status" =~ ^[0-9]+$ ]] || return 1
  return "$records_status"
}
