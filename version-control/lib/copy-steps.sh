# shellcheck shell=bash
# The steps of a copy's make or refresh, or of its caller's work in a copy:
# each one's output kept in the log the caller names, never on the terminal,
# as git's messages may carry a url and a url may hold a credential. Only a
# step whose output its caller reads hands that output to the caller, and its
# errors stay in the log. Expects the words library sourced.

# A copy's log lies beside the copy's folder, named for it, as its record
# does, so it goes with the copy and no file inside the copy can pass for it.
COPY_LOG_SUFFIX=".log"

# Where the log of the copy at the given folder lies.
copy_log_path() {
  printf '%s%s\n' "${1%/}" "$COPY_LOG_SUFFIX"
}

# Ends the step that calls it: writes the failure to the log, says on stdout
# what the word named prints, called with the arguments after it, and exits.
# Called only inside a subshell, which it ends: the make's, or the one that
# reads a step's output.
fail_copy() {
  local log="$1" reason
  shift
  reason="$("$@")"
  copy_failed_log "$reason" >>"$log"
  printf '%s\n' "$reason"
  exit 1
}

# Splits a step's arguments into the two arrays named: the word naming the
# step with the word's arguments, up to --, then the command. The first --
# ends the word, so no argument of a word is ever --.
# shellcheck disable=SC2034 # The arrays are the caller's, filled through their names.
split_copy_step() {
  # The locals carry a prefix, so the caller's array names never meet one.
  local -n split_word="$1" split_command="$2"
  shift 2
  split_word=()
  while [ "$#" -gt 0 ] && [ "$1" != -- ]; do
    split_word+=("$1")
    shift
  done
  shift
  split_command=("$@")
}

# Runs one step. Takes the log, the word naming the step and the word's
# arguments, then --, then the command.
run_copy_step() {
  local log="$1" what
  local -a word step_command
  shift
  split_copy_step word step_command "$@"
  what="$("${word[@]}")"
  copy_step_heading_log "$what" >>"$log"
  "${step_command[@]}" >>"$log" 2>&1 || fail_copy "$log" "${word[@]}"
}

# Runs one step whose output its caller reads: prints what the command
# printed, and keeps that in the log after the step's heading, with the
# command's errors. Takes what run_copy_step takes, and fails as it does,
# printing the step's words in place of the output.
read_copy_step() {
  local log="$1" what said
  local -a word step_command
  shift
  split_copy_step word step_command "$@"
  what="$("${word[@]}")"
  copy_step_heading_log "$what" >>"$log"
  if ! said="$("${step_command[@]}" 2>>"$log")"; then
    [ -z "$said" ] || printf '%s\n' "$said" >>"$log"
    fail_copy "$log" "${word[@]}"
  fi
  [ -n "$said" ] || return 0
  printf '%s\n' "$said" | tee -a -- "$log"
}
