# shellcheck shell=bash
# Holds: who holds which of a caller's named things, since when, taken in one
# step. Expects the hold text library sourced.
#
# A hold is a symbolic link in the holds folder the caller names, named for
# the thing held, whose target is the hold's text. Making a link is one step
# that fails where one already stands, so two takers at the same instant never
# both get a thing; and the link carries who and since when inside it, so
# nobody ever reads a hold half written. A lock folder with files in it was
# passed over for that reason: between making the folder and writing its
# files, a reader sees a hold with no holder, and a taker that dies there
# leaves one nothing can age.
#
# Changing a hold that stands, by a take-back or a removal, is a read and a
# write, so it runs under a lock of that hold's own, a folder in the locks
# folder the caller names. The caller makes both folders.

# A lock is held for a moment only, so one older than this was left by a
# process killed inside that moment, and is cleared.
HOLDS_LOCK_LEFTOVER_MINUTES=1

# How long a removal waits before it asks again for a lock another holds: a
# lock is held for a moment only.
HOLDS_LOCK_RETRY_SECONDS=0.05

# The clock's reading a hold's text carries: "<epoch seconds> <utc time>",
# from one reading, so the two never disagree. Both fields come from the clock
# rather than one being formatted from the other: formatting a given epoch
# takes different options on GNU and BSD date.
read_hold_clock() {
  date -u '+%s %Y-%m-%dT%H:%M:%SZ'
}

# The hold's path, given the holds folder and the thing's name. Status 1 for
# a name that is no hold name, which could reach outside the folder.
to_hold_path() {
  is_hold_name "$2" || return 1
  printf '%s/%s\n' "$1" "$2"
}

# The hold's text, given the holds folder and the thing's name. Status 1,
# printing nothing, where the thing is free.
read_hold() {
  local link
  link="$(to_hold_path "$1" "$2")" || return 1
  readlink -- "$link" 2>/dev/null
}

# Holds the thing for the text given. Status 1 where a hold already stands.
# -n keeps ln from treating a standing link as a folder to put the new link
# inside.
make_hold() {
  local link
  link="$(to_hold_path "$1" "$2")" || return 1
  ln -sn -- "$3" "$link" 2>/dev/null
}

# Takes the hold's lock, given the locks folder and the thing's name. Status 1
# where another holds it, 2 where it cannot be made at all.
#
# Two processes clearing the same leftover at the same instant could both get
# through, a race that needs a kill first. A lock find cannot read, most often
# one that is not there, is no leftover.
lock_hold() {
  local lock leftover
  lock="$(to_hold_path "$1" "$2")" || return 2
  leftover="$(find "$lock" -maxdepth 0 -mmin "+$HOLDS_LOCK_LEFTOVER_MINUTES" 2>/dev/null)" || leftover=""
  if [ -n "$leftover" ]; then
    rmdir -- "$lock" 2>/dev/null || true
  fi
  mkdir -- "$lock" 2>/dev/null && return 0
  [ -d "$lock" ] && return 1
  return 2
}

unlock_hold() {
  rmdir -- "$1/$2"
}

# Takes the hold back for the fresh text, where its text is still the one
# given. Status 1 where another taker got there first, or the hold is no
# longer the one given. Under the lock, two takers that judged the same hold
# free to take never both win: without it, the second would remove the hold
# the first had just made, and both would work on one thing.
take_back_hold() {
  local holds="$1" locks="$2" name="$3" standing="$4" fresh="$5" link current taken=1
  lock_hold "$locks" "$name" || return 1
  current="$(read_hold "$holds" "$name")" || current=""
  if [ "$current" = "$standing" ]; then
    link="$(to_hold_path "$holds" "$name")"
    rm -f -- "$link"
    if make_hold "$holds" "$name" "$fresh"; then
      taken=0
    fi
  fi
  unlock_hold "$locks" "$name"
  return "$taken"
}

# Holds one of the things named for the text given, and prints its name: a
# free one first, then one whose standing hold the rule named lets go. The
# rule is the caller's function, called with the thing's name and its hold's
# text: an age alone, or more besides. Status 1 where every thing is held and
# the rule lets none go.
hold_one_of() {
  local holds="$1" locks="$2" fresh="$3" rule="$4" name standing
  shift 4
  for name in "$@"; do
    if make_hold "$holds" "$name" "$fresh"; then
      printf '%s\n' "$name"
      return 0
    fi
  done
  for name in "$@"; do
    standing="$(read_hold "$holds" "$name")" || continue
    if "$rule" "$name" "$standing" && take_back_hold "$holds" "$locks" "$name" "$standing" "$fresh"; then
      printf '%s\n' "$name"
      return 0
    fi
  done
  return 1
}

# Removes the hold where its text is still the one given: a hold taken back
# and made anew by another is theirs, and is left standing. It waits for a
# lock another holds, as that one may be taking the hold back. Status 0 where
# the hold given stands no more; 1 where its lock cannot be made.
remove_hold() {
  local holds="$1" locks="$2" name="$3" given="$4" link current lock_status
  while true; do
    lock_status=0
    lock_hold "$locks" "$name" || lock_status=$?
    [ "$lock_status" -ne 1 ] && break
    sleep "$HOLDS_LOCK_RETRY_SECONDS"
  done
  [ "$lock_status" -eq 0 ] || return 1
  current="$(read_hold "$holds" "$name")" || current=""
  if [ "$current" = "$given" ]; then
    link="$(to_hold_path "$holds" "$name")"
    rm -f -- "$link"
  fi
  unlock_hold "$locks" "$name"
}
