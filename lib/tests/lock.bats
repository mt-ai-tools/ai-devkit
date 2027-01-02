bats_require_minimum_version 1.5.0

# Behavior tests for the lock runner: a command or a function runs while its
# name's lock is held, its status handed back; a second taker of the name
# waits, one of another name does not; a taker past the wait is refused; a
# holder killed gives the lock up; every name gets a file of its own directly
# inside the folder; what cannot be a lock is refused, and so are settings
# that cannot be read.
#
# The runner is loaded from a copy of the kit's shared library laid as a plain
# folder into a throwaway git project, so each test hands it a settings file
# of its own.

load ../testing/wait

setup() {
  # Git reads no config but the suite's own: a home of its own for the
  # inherited global level, and no system level.
  export HOME="$BATS_TEST_TMPDIR/home"
  export GIT_CONFIG_NOSYSTEM=1
  export GIT_AUTHOR_NAME=suite GIT_AUTHOR_EMAIL=suite@example.invalid
  export GIT_COMMITTER_NAME=suite GIT_COMMITTER_EMAIL=suite@example.invalid
  mkdir -p "$HOME"
  project="$BATS_TEST_TMPDIR/project"
  git init --quiet -b main "$project"
  git -C "$project" commit --quiet --allow-empty -m first
  mkdir -p "$project/tools/kit"
  cp -R "$BATS_TEST_DIRNAME/.." "$project/tools/kit/lib"
  runner="$project/tools/kit/lib/runners/lock.sh"
  config="$project/aidk-config.env"
  # shellcheck source=../runners/lock.sh
  . "$runner"
  folder="$BATS_TEST_TMPDIR/locks"
  marks="$BATS_TEST_TMPDIR/marks"
  mkdir "$marks"
  # What a holder runs: it notes itself in, waits until it is let go, and
  # notes itself out. Its process id is kept, so a test can see it run on.
  holder="$BATS_TEST_TMPDIR/hold.sh"
  cat >"$holder" <<'EOF'
#!/usr/bin/env bash
marks="$1" who="$2"
echo "$$" >"$marks/$who.pid"
echo "$who in" >>"$marks/log"
touch "$marks/$who.in"
until [ -e "$marks/$who.go" ]; do sleep 0.05; done
echo "$who out" >>"$marks/log"
EOF
  chmod +x "$holder"
  takers=()
}

# Ends every taker's process group, its holder in it, whatever point the
# test stopped at: a wait that gave up before a holder kept its process id
# leaves nothing behind either.
teardown() {
  local group
  for group in "${takers[@]}"; do
    kill -- "-$group" 2>/dev/null || true
  done
}

# Starts a taker in a shell of its own, in the background, holding the lock
# of the name given under the who given until let_go; its shell's process id
# is in $taker. The shell leads a process group of its own, so the teardown
# can end it and all it started.
start_taker() {
  # shellcheck disable=SC2016 # The inner shell expands its own arguments.
  setsid bash -c '. "$1" && run_under_lock "$2" "$3" "$4" "$5" "$6"' _ \
    "$runner" "$folder" "$1" "$holder" "$marks" "$2" &
  taker=$!
  takers+=("$taker")
}

# Whether the who given has noted itself in.
noted_in() {
  [ -e "$marks/$1.in" ]
}

# Waits until the who given has noted itself in, and fails at the suites' wait
# deadline without it: a runner that never ran the holder must fail the test,
# not hang the suite.
until_in() {
  run_until_deadline 0.05 noted_in "$1"
}

let_go() {
  touch "$marks/$1.go"
}

# A taker started from now on waits the seconds given for a lock another
# holds.
wait_for() {
  printf 'AIDK_LOCK_WAIT_SECONDS=%s\n' "$1" >"$config"
}

@test "a command, and a function of the calling shell, each run under the lock, its status handed back" {
  file="$(to_lock_file "$folder" one)"
  # Exits 3 where the lock is held by another, 9 where it is free.
  # shellcheck disable=SC2016 # The inner shell expands its own argument.
  run run_under_lock "$folder" one bash -c 'flock --nonblock "$1" true && exit 9; exit 3' _ "$file"
  [ "$status" -eq 3 ]
  held_function() {
    flock --nonblock "$file" true && return 9
    return 4
  }
  run run_under_lock "$folder" one held_function
  [ "$status" -eq 4 ]
}

@test "a second taker of the name waits, and runs once the first has ended; a taker of another name runs at once" {
  start_taker one first
  first="$taker"
  until_in first
  wait_for 0
  run run_under_lock "$folder" two touch "$marks/other.ran"
  [ "$status" -eq 0 ]
  [ -e "$marks/other.ran" ]
  rm "$config"
  start_taker one second
  second="$taker"
  sleep 0.5
  [ ! -e "$marks/second.in" ]
  let_go first
  wait "$first"
  until_in second
  let_go second
  wait "$second"
  order="$(cat "$marks/log")"
  [ "$order" = $'first in\nfirst out\nsecond in\nsecond out' ]
}

@test "a taker past the wait limit is refused with the runner's words, its command not run" {
  start_taker one first
  until_in first
  wait_for 1
  run --separate-stderr run_under_lock "$folder" one touch "$marks/ran"
  [ "$status" -eq "$LOCK_REFUSED" ]
  note="$(lock_wait_note one 1)"
  [ "$stderr" = "$note" ]
  [ ! -e "$marks/ran" ]
}

# The holder's own command is left running, as a program it started would be:
# the lock must not stay with it.
@test "a holder ended with a kill signal: the next taker gets the lock at once" {
  start_taker one first
  until_in first
  kill -KILL "$taker"
  wait "$taker" || true
  wait_for 0
  run run_under_lock "$folder" one touch "$marks/ran"
  [ "$status" -eq 0 ]
  [ -e "$marks/ran" ]
  [ ! -e "$marks/first.go" ]
  left="$(cat "$marks/first.pid")"
  kill -0 "$left"
}

@test "names with a slash, a .. or a leading dot each get a lock file directly inside the folder, never one another's" {
  parent="$BATS_TEST_TMPDIR/parent"
  mkdir "$parent"
  named="$parent/locks"
  names=("a/b" "a%2Fb" ".." "../x" ".hidden" "a.b" "a%2Eb")
  for name in "${names[@]}"; do
    run run_under_lock "$named" "$name" true
    [ "$status" -eq 0 ]
  done
  beside="$(ls -A "$parent")"
  [ "$beside" = "locks" ]
  files="$(find "$named" -mindepth 1 -maxdepth 1 -type f ! -name '.*')"
  count="$(wc -l <<<"$files")"
  [ "$count" -eq "${#names[@]}" ]
  everything="$(find "$named" -mindepth 1)"
  count="$(wc -l <<<"$everything")"
  [ "$count" -eq "${#names[@]}" ]
}

@test "an empty name, and a lock that cannot be made, are refused, the command not run" {
  run --separate-stderr run_under_lock "$folder" "" touch "$marks/ran"
  [ "$status" -eq "$LOCK_REFUSED" ]
  note="$(lock_name_note)"
  [ "$stderr" = "$note" ]
  nowhere="$BATS_TEST_TMPDIR/nowhere/locks"
  run --separate-stderr run_under_lock "$nowhere" one touch "$marks/ran"
  [ "$status" -eq "$LOCK_REFUSED" ]
  file="$(to_lock_file "$nowhere" one)"
  note="$(lock_file_note one "$file")"
  [ "$stderr" = "$note" ]
  mkdir "$folder"
  chmod 500 "$folder"
  run --separate-stderr run_under_lock "$folder" one touch "$marks/ran"
  chmod 700 "$folder"
  [ "$status" -eq "$LOCK_REFUSED" ]
  file="$(to_lock_file "$folder" one)"
  note="$(lock_file_note one "$file")"
  [ "$stderr" = "$note" ]
  [ ! -e "$marks/ran" ]
}

@test "a taker whose settings cannot be read is refused with the reader's words, its command not run" {
  wait_for soon
  run --separate-stderr run_under_lock "$folder" one touch "$marks/ran"
  [ "$status" -eq "$LOCK_REFUSED" ]
  note="$(config_bad_number_note 1 AIDK_LOCK_WAIT_SECONDS soon)"
  [ "$stderr" = "$note" ]
  [ ! -e "$marks/ran" ]
}
