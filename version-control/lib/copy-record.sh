# shellcheck shell=bash
# The writing of the record beside a copy: whom the copy was made for, from
# which project, at whose asking, and what its make left changed. Where the
# record lies and what its lines hold is the kit's record reader's, which this
# writes by. Expects the kit's copy record reader and the hold text library
# sourced.
#
# A record is written whole into a file beside it and then renamed over it, so
# no reader ever finds half a record. Two writes to one record at the same
# instant keep only the later: only one session stands in a copy, so only one
# writes to its record again.

# Writes the record whole. Takes the copy's folder, the project it was made
# from, the program that asked or nothing, the changed files one per line or
# nothing, then each name the holder goes by, the one the copy is named for
# first. Status 1, writing nothing, for a name that is no hold name, or a
# value the record would not read back as written.
write_copy_record() {
  local copy="$1" project="$2" program="$3" changed="$4" holder text record written
  shift 4
  for holder in "$@"; do
    is_hold_name "$holder" || return 1
  done
  text="$(to_copy_record_text "$project" "$program" "$changed" "$@")" || return 1
  record="$(copy_record_path "$copy")"
  # The file written lies beside the copies and begins with a dot, which no
  # copy's name may. Named any other way, a sweep that a take runs meanwhile
  # reads it as a copy that a make cut short, and removes it before the rename.
  written="$(mktemp -- "$(dirname -- "$record")/.$(basename -- "$record").XXXXXX")" || return 1
  if ! printf '%s\n' "$text" >"$written" || ! mv -f -- "$written" "$record"; then
    rm -f -- "$written"
    return 1
  fi
}

# Adds a name the holder goes by to the record, after the names it holds; a
# name it holds already changes nothing. Status 1 where the record cannot be
# read or written.
add_copy_record_holder() {
  local copy="$1" holder="$2" text standing project program changed held
  local -a holders=()
  text="$(read_copy_record "$copy")" || return 1
  held="$(copy_record_holders "$text")"
  mapfile -t holders <<<"$held"
  for standing in "${holders[@]}"; do
    [ "$standing" != "$holder" ] || return 0
  done
  project="$(copy_record_project "$text")"
  program="$(copy_record_program "$text")"
  changed="$(copy_record_changed "$text")"
  write_copy_record "$copy" "$project" "$program" "$changed" "${holders[@]}" "$holder"
}

# Names a new program as the one that asked, in place of the one the record
# names, if any. Takes the copy's folder, then the program as "<process id>
# <start time>". Status 1 where the record cannot be read or written.
set_copy_record_program() {
  local copy="$1" program="$2" text project changed held
  local -a holders=()
  [ -n "$program" ] || return 1
  text="$(read_copy_record "$copy")" || return 1
  held="$(copy_record_holders "$text")"
  mapfile -t holders <<<"$held"
  project="$(copy_record_project "$text")"
  changed="$(copy_record_changed "$text")"
  write_copy_record "$copy" "$project" "$program" "$changed" "${holders[@]}"
}
