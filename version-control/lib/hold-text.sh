# shellcheck shell=bash
# A hold's text: who holds a thing and since when, written into the hold
# itself, so no reader ever finds a hold that names no holder. Transforms
# only.
#
# The text is "<holder> <epoch seconds> <utc time>", which a caller may follow
# with fields of its own, each one word.

# A holder is printed back in refusals and lists, and a thing held is named
# in a path, so both are kept to characters that cannot break a line, pass
# for an option, climb out of a folder, or hide as a dot file.
HOLDS_NAME_PATTERN='^[A-Za-z0-9][A-Za-z0-9._@:-]*$'

# The clock's reading as a hold's text carries it.
HOLDS_CLOCK_PATTERN='^[0-9]+ [0-9]{4}-[0-9]{2}-[0-9]{2}T[0-9]{2}:[0-9]{2}:[0-9]{2}Z$'

# Whether the word may name a holder, or a thing held.
is_hold_name() {
  [[ "$1" =~ $HOLDS_NAME_PATTERN ]]
}

# The hold's text, given the holder, the clock's reading and the caller's own
# fields. Status 1, printing nothing, for a holder that is no hold name, a
# reading of another shape, or a field that is empty or holds a space or a
# line break: any of those would be read back as other fields.
to_hold_text() {
  local holder="$1" clock="$2" field
  shift 2
  is_hold_name "$holder" || return 1
  [[ "$clock" =~ $HOLDS_CLOCK_PATTERN ]] || return 1
  for field in "$@"; do
    [[ "$field" =~ ^[^[:space:]]+$ ]] || return 1
  done
  if [ "$#" -gt 0 ]; then
    printf '%s %s %s\n' "$holder" "$clock" "$*"
  else
    printf '%s %s\n' "$holder" "$clock"
  fi
}

to_hold_holder() {
  local holder
  read -r holder _ <<<"$1"
  printf '%s\n' "$holder"
}

# The epoch seconds the hold was made at. Status 1, printing nothing, where
# the text carries none.
to_hold_epoch() {
  local epoch
  read -r _ epoch _ <<<"$1"
  [[ "$epoch" =~ ^[0-9]+$ ]] || return 1
  printf '%s\n' "$epoch"
}

# The UTC time the hold was made at, as people read it.
to_hold_since() {
  local since
  read -r _ _ since _ <<<"$1"
  printf '%s\n' "$since"
}

# Whether the hold was made more than the seconds given before the epoch
# given. A text that carries no epoch counts as older: no command of the kit
# writes one, and a hold that could never age would keep its thing from every
# taker for good.
is_hold_older_than() {
  local text="$1" now="$2" seconds="$3" epoch
  epoch="$(to_hold_epoch "$text")" || return 0
  [ $((now - epoch)) -gt "$seconds" ]
}
