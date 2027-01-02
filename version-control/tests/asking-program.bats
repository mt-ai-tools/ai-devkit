bats_require_minimum_version 1.5.0

# Behavior tests for the asking program: the nearest Claude Code program above
# a process found with its start time, none found above a process with no such
# program, and a program running only while its id and start time both hold.
#
# A stand-in Claude Code program is bash started through a link named as the
# real program is, so the kernel names its process so; it runs a shell that
# runs a sleep, the process the search starts from. The suite may itself run
# under a real Claude Code program, further up: the search must stop at the
# nearer one.

load ../../lib/testing/wait

setup() {
  part="$BATS_TEST_DIRNAME/.."
  . "$part/lib/asking-program.sh"
  stand_in="$BATS_TEST_TMPDIR/bin"
  mkdir -p "$stand_in"
  bash_program="$(command -v bash)"
  ln -s "$bash_program" "$stand_in/$ASKING_PROGRAM_NAME"
  started=()
  groups=()
}

# Ends every stand-in's process group, all it started in it, whatever point
# the test stopped at, then every other process started: a wait that gave up
# before the sleeper's id was read leaves nothing behind either.
teardown() {
  local group pid
  for group in "${groups[@]}"; do
    kill -- "-$group" 2>/dev/null || true
  done
  for pid in "${started[@]}"; do
    kill "$pid" 2>/dev/null || true
  done
}

# Waits until the file holds a line; status 1 at the suites' wait deadline.
wait_for_file() {
  run_until_deadline 0.01 test -s "$1"
}

# Starts the stand-in program, a shell under it, and a sleep under that; sets
# program_pid and sleeper_pid. The trailing `true` keeps each shell from
# handing its process over to the command it runs. The stand-in leads a
# process group of its own, so the teardown can end it and all under it.
start_under_stand_in() {
  # shellcheck disable=SC2016 # The stand-in's own bash expands these, not the test.
  setsid "$stand_in/$ASKING_PROGRAM_NAME" -c 'bash -c "sleep 60 & echo \$! >\"$1\"; wait; true" _ "$1"; true' _ "$BATS_TEST_TMPDIR/sleeper" &
  program_pid=$!
  groups+=("$program_pid")
  wait_for_file "$BATS_TEST_TMPDIR/sleeper"
  sleeper_pid="$(<"$BATS_TEST_TMPDIR/sleeper")"
}

# Starts a sleep whose parent ends at once, so it is handed to a process far
# above the suite; sets orphan_pid. It sleeps until it is ended: a kill that
# does nothing leaves it living past the suites' wait deadline.
start_orphan() {
  (sleep infinity >/dev/null 2>&1 & echo $! >"$BATS_TEST_TMPDIR/orphan")
  orphan_pid="$(<"$BATS_TEST_TMPDIR/orphan")"
  started+=("$orphan_pid")
}

# The start time the kernel lists for the process, field 22 of its state line,
# spelled out here rather than read through the library.
kernel_start_of() {
  awk '{ sub(/.*\) /, ""); print $20 }' "/proc/$1/stat"
}

@test "the nearest Claude Code program above a process is found with its start time" {
  start_under_stand_in
  start="$(kernel_start_of "$program_pid")"
  run find_asking_program "$sleeper_pid"
  [ "$status" -eq 0 ]
  [ "$output" = "$program_pid $start" ]
}

@test "no program is found above a process with no Claude Code program above it" {
  start_orphan
  run find_asking_program "$orphan_pid"
  [ "$status" -eq 0 ]
  [ -z "$output" ]
}

@test "no program is found from a process that does not live" {
  start_orphan
  kill "$orphan_pid"
  run_until_deadline 0.01 test ! -e "/proc/$orphan_pid"
  run find_asking_program "$orphan_pid"
  [ "$status" -eq 0 ]
  [ -z "$output" ]
}

@test "a program runs while its id and start time hold, and not once it is gone" {
  start_under_stand_in
  start="$(kernel_start_of "$program_pid")"
  run is_program_running "$program_pid" "$start"
  [ "$status" -eq 0 ]
  run is_program_running "$program_pid" "$((start + 1))"
  [ "$status" -eq 1 ]
  kill "$sleeper_pid" "$program_pid"
  wait "$program_pid" || true
  run is_program_running "$program_pid" "$start"
  [ "$status" -eq 1 ]
}

@test "a name with spaces and parentheses is read whole, and fields after it counted" {
  line='77 (my (odd) name) S 12 77 77 0 -1 0 0 0 0 0 0 0 0 0 20 0 1 0 555 0'
  run to_process_name "$line"
  [ "$output" = "my (odd) name" ]
  run to_process_field "$line" 4
  [ "$output" = 12 ]
  run to_process_field "$line" 22
  [ "$output" = 555 ]
}
