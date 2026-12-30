bats_require_minimum_version 1.5.0

# Behavior tests for a step whose output its caller reads: the output printed
# and kept in the log under the step's heading, the command's errors kept in
# the log and never printed, and a failing command failing the step with the
# step's words in place of its output.

setup() {
  part="$BATS_TEST_DIRNAME/.."
  . "$part/lib/words.sh"
  . "$part/lib/copy-steps.sh"
  log="$BATS_TEST_TMPDIR/copy.log"
}

# The words naming the step, for the subject given.
listing_step_log() {
  printf 'list the parts of %s\n' "$1"
}

# A command that says two lines and an error, then ends with the status given.
say_parts() {
  printf 'first part\nsecond part\n'
  printf 'a warning\n' >&2
  return "$1"
}

@test "a step's output is printed alone, and stands in the log under the step's heading after its errors" {
  run --separate-stderr read_copy_step "$log" listing_step_log one -- say_parts 0
  [ "$status" -eq 0 ]
  [ "$output" = "$(printf 'first part\nsecond part')" ]
  [ -z "$stderr" ]
  words="$(listing_step_log one)"
  heading="$(copy_step_heading_log "$words")"
  logged="$(cat "$log")"
  expected="$(printf '%s\na warning\nfirst part\nsecond part' "$heading")"
  [ "$logged" = "$expected" ]
}

@test "a failing step prints the step's words, not its output, and leaves the failure and the errors in the log" {
  run --separate-stderr read_copy_step "$log" listing_step_log one -- say_parts 3
  [ "$status" -eq 1 ]
  words="$(listing_step_log one)"
  [ "$output" = "$words" ]
  [ -z "$stderr" ]
  grep -qxF 'a warning' "$log"
  last="$(tail -n 1 "$log")"
  failed="$(copy_failed_log "$words")"
  [ "$last" = "$failed" ]
}
