#!/usr/bin/env bash
# Running a command, or a function of the shell that sourced this, while it
# holds the lock of a name, in one place: on flock, so the kernel gives the
# lock up when its holder ends, however it ends, and no lock is ever left
# behind to clear. Sourced, never executed.
#
# A lock is a file named for the name, directly inside the folder the caller
# names. The file stays after its holder ends: removing it would let a taker
# that opened it a moment before lock a file nobody else can find any more.

# How long a taker waits for a lock another holds before it is refused. A
# holder holds a lock for a write and a local commit, never for the network,
# so seconds at most; the wait is many times that, for a loaded machine.
LOCK_WAIT_SECONDS=30

# The status of a taker refused, by a name that cannot be a lock, a lock that
# cannot be made, or the wait run out. It is sysexits' "try again later",
# away from the 0 and 1 most commands end with: a command run under the lock
# hands back its own status, and only a command that ends with this one could
# be taken for a refusal.
LOCK_REFUSED=75

# --- The words a refusal hands the operator, in one place, so the suite
# asserts the wiring rather than the wording.

lock_name_note() {
  printf 'An empty name names no lock.\n'
}

lock_file_note() {
  printf 'The lock %s cannot be made at %s.\n' "$1" "$2"
}

lock_wait_note() {
  printf 'The lock %s is held by another, and was not given up within %s seconds.\n' "$1" "$2"
}

# --- Transforms.

# The lock's file, given the folder and the name. Every byte of the name but a
# letter, a digit, a hyphen and an underscore is written as %XX, its value in
# hex, as a URL writes it. So no file name holds a slash or a dot, none leaves
# the folder or hides in it, and two names never share a file: the percent
# sign is written so too. Status 1 for an empty name.
to_lock_file() {
  local folder="$1" name="$2" file="" byte index LC_ALL=C
  [ -n "$name" ] || return 1
  for ((index = 0; index < ${#name}; index++)); do
    byte="${name:index:1}"
    if [[ "$byte" == [A-Za-z0-9_-] ]]; then
      file+="$byte"
    else
      file+="$(printf '%%%02X' "'$byte")"
    fi
  done
  printf '%s/%s\n' "$folder" "$file"
}

# --- Runs.

# Runs the command given, with its arguments, while it holds the lock of the
# name given in the folder given, and hands back the command's status. The
# folder is made where it does not stand; the folder it lies in must. Where
# another holds the lock, it waits up to LOCK_WAIT_SECONDS. Refused with the
# reason on stderr and LOCK_REFUSED, the command not run, for an empty name, a
# lock that cannot be made, and a wait run out.
run_under_lock() {
  local folder="$1" name="$2" file fd status
  shift 2
  if ! file="$(to_lock_file "$folder" "$name")"; then
    lock_name_note >&2
    return "$LOCK_REFUSED"
  fi
  [ -d "$folder" ] || mkdir -- "$folder" 2>/dev/null || true
  if ! { exec {fd}>>"$file"; } 2>/dev/null; then
    lock_file_note "$name" "$file" >&2
    return "$LOCK_REFUSED"
  fi
  if ! flock --wait "$LOCK_WAIT_SECONDS" "$fd"; then
    exec {fd}>&-
    lock_wait_note "$name" "$LOCK_WAIT_SECONDS" >&2
    return "$LOCK_REFUSED"
  fi
  # The command does not get the lock's descriptor. A program it starts that
  # outlives it, or outlives this shell killed, would hold the lock on with
  # nobody waiting for it to end. The shell keeps its own copy of the
  # descriptor, closed to the programs it starts, so the lock holds meanwhile.
  # Under the caller's errexit a failing command ends the shell here, as it
  # would without the lock, and the kernel gives the lock up.
  "$@" {fd}>&-
  status=$?
  exec {fd}>&-
  return "$status"
}
