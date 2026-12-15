bats_require_minimum_version 1.5.0

# Behavior tests for how any command stops: a refusal under the name given, a
# failure naming its log, and a failure framing words already said. Each
# exits with status 1, says one line on stderr, and nothing on stdout.

setup() {
  part="$BATS_TEST_DIRNAME/.."
  . "$part/lib/words.sh"
  . "$part/lib/stopping.sh"
  log="$BATS_TEST_TMPDIR/some-copy.log"
}

# The run stopped with status 1, said nothing on stdout, and said only the
# line given on stderr.
stopped_saying() {
  [ "$status" -eq 1 ]
  [ -z "$output" ]
  [ "${#stderr_lines[@]}" -eq 1 ]
  [ "$stderr" = "$1" ]
}

@test "a refusal is said under the name given, with the word's arguments" {
  run --separate-stderr refuse_command some-command copy_folder_taken_note /some/folder
  reason="$(copy_folder_taken_note /some/folder)"
  expected="$(version_control_refused_note some-command "$reason")"
  stopped_saying "$expected"
}

@test "a failure is said under the name given, and names its log" {
  run --separate-stderr fail_command some-command "$log" copy_folder_taken_note /some/folder
  reason="$(copy_folder_taken_note /some/folder)"
  expected="$(version_control_failed_note some-command "$reason" "$log")"
  stopped_saying "$expected"
}

@test "a failure frames words handed in, and names its log" {
  said="$(copy_no_default_branch_note "sub-repository mods/one")"
  run --separate-stderr fail_command_saying some-command "$log" "$said"
  expected="$(version_control_failed_note some-command "$said" "$log")"
  stopped_saying "$expected"
}
