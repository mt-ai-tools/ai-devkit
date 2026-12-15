# shellcheck shell=bash
# The Claude Code program that asked for a copy, and whether it still runs.
# A program is told by its process id and its start time together: an id is
# given again once its process ends, and a start time keeps a new process
# under an old id from passing for the old one.
#
# Read from Linux's process table. Where there is none, no program is found,
# and a copy then records none: a copy that names no program is never taken
# for one whose holder has gone.

# The name the kernel gives the Claude Code program's process.
ASKING_PROGRAM_NAME=claude

# Where the kernel lists each process's state.
ASKING_PROGRAM_PROCESSES=/proc

# The fields of a process's state line, counted from 1 as the kernel's own
# reference counts them: the name in parentheses is the second.
ASKING_PROGRAM_PARENT_FIELD=4
ASKING_PROGRAM_START_FIELD=22

# --- Transforms: values in, values out.

# The name in a process's state line. The name may hold spaces and
# parentheses, so it runs from the first "(" to the last ")".
to_process_name() {
  local name="${1#*(}"
  printf '%s\n' "${name%)*}"
}

# One field of a process's state line, counted as the kernel counts them.
# Fields after the name are counted from the last ")", as the name itself may
# hold a ")" and spaces.
to_process_field() {
  local -a fields=()
  read -ra fields <<<"${1##*)}"
  # The first field after the name is the third.
  printf '%s\n' "${fields[$2 - 3]}"
}

# --- Reads: they look at the world and change nothing.

# A process's state line. Status 1, printing nothing, where no such process
# lives or its line cannot be read.
read_process_state() {
  local state
  [[ "$1" =~ ^[0-9]+$ ]] || return 1
  { state="$(<"$ASKING_PROGRAM_PROCESSES/$1/stat")"; } 2>/dev/null || return 1
  [ -n "$state" ] || return 1
  printf '%s\n' "$state"
}

# The Claude Code program nearest above the process given, the process itself
# included, as "<process id> <start time>"; nothing where none lies above it,
# as when a person types the command. A process whose line cannot be read
# ends the search with nothing found, so a copy then records no program.
find_asking_program() {
  local pid="$1" state name start
  while [[ "$pid" =~ ^[0-9]+$ ]] && [ "$pid" -gt 0 ]; do
    state="$(read_process_state "$pid")" || return 0
    name="$(to_process_name "$state")"
    if [ "$name" = "$ASKING_PROGRAM_NAME" ]; then
      start="$(to_process_field "$state" "$ASKING_PROGRAM_START_FIELD")"
      printf '%s %s\n' "$pid" "$start"
      return 0
    fi
    pid="$(to_process_field "$state" "$ASKING_PROGRAM_PARENT_FIELD")"
  done
}

# The start time of the process with the id given. Status 1, printing
# nothing, where no such process lives or its line cannot be read.
read_process_start() {
  local state
  state="$(read_process_state "$1")" || return 1
  to_process_field "$state" "$ASKING_PROGRAM_START_FIELD"
}

# Whether a process with the id given lives, started at the start time given.
is_program_running() {
  local start
  start="$(read_process_start "$1")" || return 1
  [ "$start" = "$2" ]
}

# Whether the process table can be read and shows no process with the id and
# start time given. Where it cannot be read, nothing counts as gone, so
# nothing is taken from a process that may still run.
is_program_gone() {
  [ -d "$ASKING_PROGRAM_PROCESSES" ] || return 1
  ! is_program_running "$1" "$2"
}
