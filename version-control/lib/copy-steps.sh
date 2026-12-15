# shellcheck shell=bash
# The steps of a copy's make or refresh: each one's output kept in the log the
# caller names, never on the terminal, as git's messages may carry a url and a
# url may hold a credential. Expects the words library sourced.

# A copy's log lies beside the copy's folder, named for it, as its record
# does, so it goes with the copy and no file inside the copy can pass for it.
COPY_LOG_SUFFIX=".log"

# Where the log of the copy at the given folder lies.
copy_log_path() {
  printf '%s%s\n' "${1%/}" "$COPY_LOG_SUFFIX"
}

# Ends the make or refresh that calls it: writes the failure to the log, says
# on stdout what the word named prints, called with the arguments after it,
# and exits. Called only inside the make's subshell, which it ends.
fail_copy() {
  local log="$1" reason
  shift
  reason="$("$@")"
  copy_failed_log "$reason" >>"$log"
  printf '%s\n' "$reason"
  exit 1
}

# Runs one step. Takes the log, the word naming the step and the word's
# arguments, then --, then the command. The first -- ends the word, so no
# argument of a word is ever --.
run_copy_step() {
  local log="$1" what
  local -a word=()
  shift
  while [ "$#" -gt 0 ] && [ "$1" != -- ]; do
    word+=("$1")
    shift
  done
  shift
  what="$("${word[@]}")"
  copy_step_heading_log "$what" >>"$log"
  "$@" >>"$log" 2>&1 || fail_copy "$log" "${word[@]}"
}
