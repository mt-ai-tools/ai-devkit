# shellcheck shell=bash
# The make of a new copy, whole: the copy made where none stands, the
# project's after-copy command run inside it, and the record written beside
# it. Expects the words, hold text, copy steps, copy, copy changes and copy
# record libraries sourced, with what each of them expects.

# Whether the word may name a copy: a holder's name that does not end as a
# copy's log or record does. Those lie beside the copy, named for it, so a copy
# named so would lie at another copy's log or record.
is_copy_name() {
  is_hold_name "$1" || return 1
  [[ "$1" != *"$COPY_LOG_SUFFIX" ]] && [[ "$1" != *"$COPY_RECORD_SUFFIX" ]]
}

# Runs the after-copy command inside the copy, with the copy's path as its one
# argument. It reads nothing: a make runs from hooks and commands that nobody
# answers, so a question would stop the make for good.
run_after_copy() (
  cd -- "$2" && "$1" "$2" </dev/null
)

# The steps after the make's checks, inside its subshell: each failure ends
# that subshell with its words on stdout. Takes what make_recorded_copy takes,
# with the copy and its log in place of the folder.
build_recorded_copy() {
  local project="$1" copy="$2" log="$3" standing="$4" left_out_name="$5" after="$6" program="$7" what changed
  # shellcheck disable=SC2034 # The make reads the array through its name.
  local -a make_kept=()
  shift 7
  refresh_copy "$project" "$copy" "$log" "$standing" "$left_out_name" make_kept || exit 1
  if [ -n "$after" ]; then
    # A path that is not absolute would be looked up on the PATH, and run a
    # program of that name from anywhere.
    [[ "$after" == /* ]] || fail_copy "$log" copy_after_copy_not_absolute_note
    if [ -e "$after" ] || [ -L "$after" ]; then
      what="$(copy_project_subject_log)"
      run_copy_step "$log" copy_after_copy_step_log "$what" -- run_after_copy "$after" "$copy"
    fi
  fi
  changed="$(read_copy_changes "$copy" "$standing")" || fail_copy "$log" copy_changes_unreadable_note
  write_copy_record "$copy" "$project" "$program" "$changed" "$@" || fail_copy "$log" copy_record_unwritten_note
}

# Makes a new copy for the holder in the folder of its kind, named for the
# holder, and writes its record last, so a copy with a record is a copy made
# whole. The record names the project, the holder's names, the program that
# asked, and what the make and the after-copy command left changed, which is
# nobody's work. Every step's output goes to the copy's log, made anew.
#
# Takes the project, the folder with no link in it, the standing, the name of
# an array of paths left out, the after-copy command or nothing, the program as
# "<process id> <start time>" or nothing, then each name the holder goes by,
# the one the copy is named for first. Where nothing stands at the command's
# path, nothing runs.
#
# Status 1, with why on stdout, which never carries a url: for a holder that
# cannot name a copy, and for a folder where something stands already, which
# is left as it stands; and where a step fails, when the copy is removed and
# its log kept.
#
# Runs in a subshell of its own, so a failure ends only the make, and the git
# variables the make clears stay set in the caller's shell.
make_recorded_copy() (
  local project="$1" folder="$2" standing="$3" left_out_name="$4" after="$5" program="$6" copy log words
  shift 6
  if ! is_copy_name "${1-}"; then
    copy_name_bad_note "$COPY_LOG_SUFFIX" "$COPY_RECORD_SUFFIX"
    exit 1
  fi
  copy="${folder%/}/$1"
  if [ -e "$copy" ] || [ -L "$copy" ]; then
    copy_folder_stands_note "$copy"
    exit 1
  fi
  log="$(copy_log_path "$copy")"
  if ! : 2>/dev/null >"$log"; then
    copy_log_unmade_note "$copy"
    exit 1
  fi
  words="$(build_recorded_copy "$project" "$copy" "$log" "$standing" "$left_out_name" "$after" "$program" "$@")" && exit 0
  rm -rf -- "$copy"
  printf '%s\n' "$words"
  exit 1
)
