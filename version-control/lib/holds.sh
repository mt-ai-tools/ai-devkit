# shellcheck shell=bash
# Holds: who holds which of a caller's named things, since when, taken in one
# step. Expects the hold text library and the kit's lock runner sourced.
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
# write, so it runs under the lock runner's lock named for the thing held, in
# the locks folder the caller names. That lock is the kernel's: it is given up
# when its holder ends, however it ends, so a process killed between the read
# and the write leaves nothing behind for the next taker to clear. A lock
# folder made with mkdir was passed over for that reason: a kill left it
# standing, and two takers clearing it at the same instant could both get
# through. The caller makes the holds folder.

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

# Puts the fresh text in place of the hold, where its text is still the one
# given. Status 1 where it is not. Run under the hold's lock only.
replace_standing_hold() {
  local holds="$1" name="$2" standing="$3" fresh="$4" link current
  current="$(read_hold "$holds" "$name")" || current=""
  [ "$current" = "$standing" ] || return 1
  link="$(to_hold_path "$holds" "$name")"
  rm -f -- "$link"
  make_hold "$holds" "$name" "$fresh"
}

# Removes the hold where its text is still the one given. Run under the hold's
# lock only.
remove_standing_hold() {
  local holds="$1" name="$2" given="$3" link current
  current="$(read_hold "$holds" "$name")" || current=""
  [ "$current" = "$given" ] || return 0
  link="$(to_hold_path "$holds" "$name")"
  rm -f -- "$link"
}

# Takes the hold back for the fresh text, where its text is still the one
# given. Status 1 where another taker got there first, the hold is no longer
# the one given, or its lock was refused. Under the lock, two takers that
# judged the same hold free to take never both win: without it, the second
# would remove the hold the first had just made, and both would work on one
# thing.
take_back_hold() {
  local holds="$1" locks="$2" name="$3" standing="$4" fresh="$5"
  is_hold_name "$name" || return 1
  run_under_lock "$locks" "$name" replace_standing_hold "$holds" "$name" "$standing" "$fresh" || return 1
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
# the hold given stands no more; 1 where its name is no hold name or its lock
# was refused.
remove_hold() {
  local holds="$1" locks="$2" name="$3" given="$4"
  is_hold_name "$name" || return 1
  run_under_lock "$locks" "$name" remove_standing_hold "$holds" "$name" "$given" || return 1
}
