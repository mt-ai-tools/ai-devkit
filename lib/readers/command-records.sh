#!/usr/bin/env bash
# Reading what a command prints into an array, with the command's own status,
# in one place. Sourced, never executed.
#
# The command runs in a process substitution, as mapfile needs, and hands its
# status down the same stream, as one last record after what it printed.
# Waiting on the substitution for its status was passed over: bash 5.3, on a
# loaded host, at times answers that the substitution is no child of the
# shell, with status 127, and a read that worked was taken for one that
# failed. A command substitution was passed over too: no variable holds a
# NUL, and it drops the trailing line breaks that tell an empty last line
# apart.

# Fills the array the caller names with the records the command prints, each
# ended by the delimiter given and without it, as mapfile -t reads them. An
# empty delimiter is a NUL. Takes the array's name, the delimiter, then the
# command and its arguments. The command's stderr goes where the caller's
# does, and its stdin is the caller's. A command read by any delimiter but a
# NUL prints no NUL: bash drops one unseen, and a last record holding only
# NULs reads as none.
#
# Status: the command's own. Status 1 where the last record is no status, as
# where the shell running the command was killed before it could hand one
# down; where the last record it printed is a number, that number is read as
# the status.
read_command_records() {
  # The locals carry a prefix, so the caller's array name never meets one.
  local -n records_into="$1"
  local records_delimiter="$2" records_count records_status
  shift 2
  # The delimiter printed before the status ends what the command printed, so
  # the status is a record of its own however the command ended.
  # shellcheck disable=SC2312 # The status comes down the stream, never from a wait.
  mapfile -t -d "$records_delimiter" records_into < <(
    if "$@"; then records_status=0; else records_status=$?; fi
    if [ -z "$records_delimiter" ]; then
      printf '\0%s' "$records_status"
    else
      printf '%s%s' "$records_delimiter" "$records_status"
    fi
  )
  records_count="${#records_into[@]}"
  [ "$records_count" -gt 0 ] || return 1
  records_status="${records_into[records_count - 1]}"
  [[ "$records_status" =~ ^[0-9]+$ ]] || return 1
  records_count=$((records_count - 1))
  # What the command printed ended with a delimiter, or was nothing at all,
  # where the record before the status is empty: that empty record is only
  # the delimiter printed before the status, and mapfile reads no record
  # after a last delimiter.
  if [ "$records_count" -gt 0 ] && [ -z "${records_into[records_count - 1]}" ]; then
    records_count=$((records_count - 1))
  fi
  records_into=("${records_into[@]:0:records_count}")
  return "$records_status"
}
