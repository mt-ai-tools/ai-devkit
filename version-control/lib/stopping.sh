# shellcheck shell=bash
# How any command of version control stops: refused, or failed with its
# output kept in a log. Each way says one line on stderr, in the frame that
# names the command, and exits with status 1. Expects the words library
# sourced.
#
# Called inside a subshell, each ends only that subshell.

# Takes the command's name, the word for why and the word's arguments.
refuse_command() {
  local name="$1" reason
  shift
  reason="$("$@")"
  refuse_command_saying "$name" "$reason"
}

# Takes the command's name and words already said, as a removal prints them
# on stdout for its caller.
refuse_command_saying() {
  version_control_refused_note "$1" "$2" >&2
  exit 1
}

# Takes the command's name, its log, the word for why and the word's
# arguments.
fail_command() {
  local name="$1" log="$2" reason
  shift 2
  reason="$("$@")"
  fail_command_saying "$name" "$log" "$reason"
}

# Takes the command's name, its log and words already said, as a failed make
# prints them on stdout for its caller.
fail_command_saying() {
  version_control_failed_note "$1" "$3" "$2" >&2
  exit 1
}
