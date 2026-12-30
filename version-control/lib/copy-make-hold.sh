# shellcheck shell=bash
# The hold a process takes on a copy's name while it makes or removes that
# copy, so of two makes of one copy at once only one makes it. Expects the
# hold text, holds and asking program libraries sourced.
#
# The hold's text names the process that took it, by its id and its start
# time, and a hold whose process the process table shows gone is taken back.
# So a make cut short blocks nothing. An age was passed over: a make runs as
# long as the after-copy command does, which nobody can bound.

# The holds and their locks lie in the folder of the copies' kind, under names
# that begin with a dot, which no copy's name may.
COPY_MAKE_HOLDS=".holds"
COPY_MAKE_LOCKS=".locks"

# The rule the holds library calls with the name and the standing hold's text:
# the hold is let go where the process it names is gone. A hold that names no
# process, taken where the process table could not be read, is never let go.
is_copy_make_hold_left() {
  local pid start
  read -r _ _ _ pid start _ <<<"$2"
  [[ "$pid" =~ ^[0-9]+$ ]] && [[ "$start" =~ ^[0-9]+$ ]] || return 1
  is_program_gone "$pid" "$start"
}

# Holds the copy's name in the kind's folder for the process given, and prints
# the hold's text, which its release takes. Takes the folder, the name and the
# process id. Status 1, printing nothing, where a process that runs holds it,
# or the hold cannot be made.
hold_copy_make() {
  local folder="$1" name="$2" pid="$3" holds locks clock start text
  holds="$folder/$COPY_MAKE_HOLDS"
  locks="$folder/$COPY_MAKE_LOCKS"
  mkdir -p -- "$holds" "$locks" 2>/dev/null || return 1
  clock="$(read_hold_clock)"
  if start="$(read_process_start "$pid")"; then
    text="$(to_hold_text "$name" "$clock" "$pid" "$start")" || return 1
  else
    text="$(to_hold_text "$name" "$clock")" || return 1
  fi
  hold_one_of "$holds" "$locks" "$text" is_copy_make_hold_left "$name" >/dev/null || return 1
  printf '%s\n' "$text"
}

# The standing hold's text on the copy's name in the kind's folder. Takes the
# folder and the name. Status 1, printing nothing, where the name is free.
read_copy_make_hold() {
  read_hold "$1/$COPY_MAKE_HOLDS" "$2"
}

# Gives the hold back. Takes the folder, the name and the hold's text.
release_copy_make() {
  remove_hold "$1/$COPY_MAKE_HOLDS" "$1/$COPY_MAKE_LOCKS" "$2" "$3"
}
