#!/usr/bin/env bash
# The record beside a copy of the project, in one place: where it lies, the
# lines it holds, and the reading of them. Whoever makes a copy writes by
# these; the config reader reads by them to find the project a copy was made
# from. Sourced, never executed.
#
# The record is read line by line as "<key> <value>" and never sourced or run,
# as the config file is. A record outside that grammar is refused whole: a
# guess about one line could hand a command the wrong project.

# The record lies beside the copy's folder, named for it, so it goes with the
# copy and no file inside the copy can pass for it.
COPY_RECORD_SUFFIX=".record"

# The record's keys. The project the copy was made from, exactly once. Each
# name the copy's holder goes by, the one it was made for first, at least one.
# The Claude Code program that asked for it, as "<process id> <start time>",
# at most once. Each file the make itself left changed, as "<mark> <path from
# the copy's root>", the mark one word.
COPY_RECORD_PROJECT="project"
COPY_RECORD_HOLDER="holder"
COPY_RECORD_PROGRAM="program"
COPY_RECORD_CHANGED="changed"

# --- Transforms: values in, values out.

# Where the record of the copy at the given folder lies.
copy_record_path() {
  printf '%s%s\n' "${1%/}" "$COPY_RECORD_SUFFIX"
}

# Whether the program is "<process id> <start time>", both whole numbers.
is_copy_record_program() {
  [[ "$1" =~ ^[0-9]+\ [0-9]+$ ]]
}

# Whether one changed file is "<mark> <path>": a mark of one word, then a path
# that is not empty.
is_copy_record_change() {
  [[ "$1" =~ ^[^[:space:]]+\ .+$ ]] && [[ "$1" != *$'\n'* ]]
}

# Whether the text is a whole record: every line a key the record holds with a
# value of that key's shape, one project, at least one holder, at most one
# program.
is_copy_record_text() {
  local line key value projects=0 holders=0 programs=0
  while IFS= read -r line; do
    key="${line%% *}"
    value="${line#* }"
    [ "$key" != "$line" ] || return 1
    case "$key" in
      "$COPY_RECORD_PROJECT")
        [[ "$value" == /* ]] || return 1
        projects=$((projects + 1)) ;;
      "$COPY_RECORD_HOLDER")
        [[ "$value" =~ ^[^[:space:]]+$ ]] || return 1
        holders=$((holders + 1)) ;;
      "$COPY_RECORD_PROGRAM")
        is_copy_record_program "$value" || return 1
        programs=$((programs + 1)) ;;
      "$COPY_RECORD_CHANGED")
        is_copy_record_change "$value" || return 1 ;;
      *) return 1 ;;
    esac
  done <<<"$1"
  [ "$projects" -eq 1 ] && [ "$holders" -ge 1 ] && [ "$programs" -le 1 ]
}

# The record's text, given the project, the program or nothing, the changed
# files one per line or nothing, then each holder's name. Status 1, printing
# nothing, where the record would not read back as written.
to_copy_record_text() {
  local project="$1" program="$2" changed="$3" text holder change
  shift 3
  # A line break in one value would be read back as a line of its own, and
  # could pass for another holder or another project.
  [[ "$project$program$*" != *$'\n'* ]] || return 1
  text="$COPY_RECORD_PROJECT $project"$'\n'
  for holder in "$@"; do
    text+="$COPY_RECORD_HOLDER $holder"$'\n'
  done
  [ -z "$program" ] || text+="$COPY_RECORD_PROGRAM $program"$'\n'
  if [ -n "$changed" ]; then
    while IFS= read -r change; do
      text+="$COPY_RECORD_CHANGED $change"$'\n'
    done <<<"$changed"
  fi
  is_copy_record_text "${text%$'\n'}" || return 1
  printf '%s' "$text"
}

# Every value the record holds under the key, one per line, in the record's
# order.
copy_record_values() {
  local line
  while IFS= read -r line; do
    [ "${line%% *}" = "$2" ] || continue
    printf '%s\n' "${line#* }"
  done <<<"$1"
}

copy_record_project() {
  copy_record_values "$1" "$COPY_RECORD_PROJECT"
}

# Each name the holder goes by, the one the copy was made for first.
copy_record_holders() {
  copy_record_values "$1" "$COPY_RECORD_HOLDER"
}

# The program that asked for the copy, or nothing where the record names none.
copy_record_program() {
  copy_record_values "$1" "$COPY_RECORD_PROGRAM"
}

copy_record_changed() {
  copy_record_values "$1" "$COPY_RECORD_CHANGED"
}

# --- Reads: they look at the world and change nothing.

# The record of the copy at the given folder, as its text. Status 1, printing
# nothing, where no record lies there, it cannot be read, or it is no whole
# record.
read_copy_record() {
  local record text
  record="$(copy_record_path "$1")"
  [ -f "$record" ] && [ -r "$record" ] || return 1
  text="$(<"$record")" || return 1
  is_copy_record_text "$text" || return 1
  printf '%s\n' "$text"
}

# The copy that the folder lies in, or nothing where it lies in none. Takes an
# absolute path with no link in it.
#
# The walk stops at the first folder up with a .git folder of its own: the top
# of the repository around, as a clone makes it. A sub-repository's top holds
# a .git file instead, so a kit mounted as one is walked past. The top is a
# copy where a record lies beside it, readable or not: a record that cannot be
# read is the reader's to refuse, never a sign of no copy.
find_copy_around() {
  local dir="$1" record
  while [ -n "$dir" ]; do
    if [ -d "$dir/.git" ]; then
      record="$(copy_record_path "$dir")"
      if [ -e "$record" ] || [ -L "$record" ]; then
        printf '%s\n' "$dir"
      fi
      return 0
    fi
    dir="${dir%/*}"
  done
}
