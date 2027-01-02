# shellcheck disable=SC2154 # The throwaway project's variables are set by the setup the suite loads.
# shellcheck disable=SC1010 # done is the organizer's subcommand here, never a loop's end.
bats_require_minimum_version 1.5.0

# Behavior tests for the organizer's one lock: an action that writes waits for
# it before it reads a brief and holds it through its commit; one that cannot
# get it in time changes nothing; and a free never takes it.
#
# Each test runs the organizer's command on a throwaway project with an
# origin. Another process holds the lock through flock, as the runner takes
# it, and is let go by the test.

load project

setup() {
  setup_project
  brief p2-required file-trash "Trash files." "[]" "[]" "[]"
  brief p2-required sharing "Share files." "[]" "[]" "[]"
  brief p3-conditional search "Search." "[file-trash]" "[]" "[]"
  commit_plans "the briefs"
  add_origin
  trash="$plans/p2-required/file-trash.md"
  # shellcheck source=../lib/actions.sh
  . "$lib/actions.sh"
  locks="$(find_project_locks)"
  lock_file="$(to_lock_file "$locks" "$ORGANIZER_LOCK_NAME")"
}

# A holder that a failed test left waiting is let go, so the suite ends.
teardown() {
  let_go
  wait
}

# Holds the organizer's lock in another process until let_go, then runs the
# command given, if any, still holding it.
hold_the_lock() {
  mkdir -p "$locks"
  # shellcheck disable=SC2016 # The holder's own bash expands these, not the test.
  flock "$lock_file" bash -c 'touch "$1"; until [ -e "$2" ]; do sleep 0.01; done; shift 2; [ "$#" -eq 0 ] || "$@"' \
    _ "$BATS_TEST_TMPDIR/holding" "$BATS_TEST_TMPDIR/let-go" "$@" &
}

# How long, in seconds of the clock, a helper below waits before it gives up.
# Counted in seconds, not tries: on a loaded host one scan of the processes
# alone takes seconds. Well under LONG_LOCK_WAIT, so a taker found waiting is
# still waiting when let go.
HELPER_DEADLINE=120

# A lock wait far longer than any load, for the cases that expect a waiter to
# get the lock: on a loaded host an organizer run takes longer than the
# runner's default wait to reach its flock and be found there.
LONG_LOCK_WAIT=600

# Waits until the other process holds the lock; status 1 after
# HELPER_DEADLINE, so a holder that never took it fails the test rather than
# hanging it.
until_holding() {
  local deadline=$((SECONDS + HELPER_DEADLINE))
  until [ -e "$BATS_TEST_TMPDIR/holding" ]; do
    [ "$SECONDS" -lt "$deadline" ] || return 1
    sleep 0.01
  done
}

# Waits until the count given of takers wait for the organizer's lock: the
# runner's flock processes that hold the lock's file open. Status 1 after
# HELPER_DEADLINE, so an action that never waits for the lock fails the test.
# Each command line is read by the shell itself, split at its NULs: a program
# started per process made one pass over a loaded host's processes take
# seconds.
until_waiting() {
  local deadline=$((SECONDS + HELPER_DEADLINE)) found process words held
  while :; do
    found=0
    for process in /proc/[0-9]*; do
      mapfile -d '' -t words 2>/dev/null <"$process/cmdline" || continue
      [ "${words[0]-}" = flock ] && [ "${words[1]-}" = --wait ] || continue
      held="$(find "$process/fd" -lname "$lock_file" 2>/dev/null)" || true
      [ -z "$held" ] || found=$((found + 1))
    done
    [ "$found" -lt "$1" ] || return 0
    [ "$SECONDS" -lt "$deadline" ] || return 1
    sleep 0.1
  done
}

let_go() {
  touch "$BATS_TEST_TMPDIR/let-go"
}

# Runs the organizer in the background with the arguments given; its status
# lands in the file named.
organizer_in_background() {
  local status_file="$1"
  shift
  (
    status=0
    organizer "$@" >/dev/null 2>"$status_file.stderr" || status=$?
    printf '%s\n' "$status" >"$status_file"
  ) &
}

# The project's settings have the runner wait the seconds given before it
# refuses a taker, added to whatever settings the project holds.
set_lock_wait() {
  printf 'AIDK_LOCK_WAIT_SECONDS=%s\n' "$1" >>"$project/aidk-config.env"
}

# Every commit, file and mark an action could change.
project_state() {
  git -C "$project" rev-parse HEAD
  git -C "$project" status --porcelain --untracked-files=all
  find "$plans" "$project/aidk-organizer" -type f -print -exec cat {} + 2>/dev/null || true
}

@test "a wait started while another process holds the lock and changes the brief under it writes the after line once the lock is free, and the other's change stands" {
  # The other process read the brief before the wait started, and writes its
  # own version back under the lock: a wait that read the brief first would
  # have its after line written over.
  changed="$BATS_TEST_TMPDIR/changed.md"
  { cat "$trash"; printf 'The other process'\''s finding.\n'; } >"$changed"
  set_lock_wait "$LONG_LOCK_WAIT"
  hold_the_lock cp "$changed" "$trash"
  until_holding
  organizer_in_background "$BATS_TEST_TMPDIR/waited" wait file-trash sharing
  until_waiting 1
  let_go
  wait
  waited="$(cat "$BATS_TEST_TMPDIR/waited")"
  text="$(cat "$trash")"
  [ "$waited" -eq 0 ]
  [[ "$text" == *$'\nafter: [sharing]\n'* ]]
  [[ "$text" == *"The other process's finding."* ]]
  actual="$(git -C "$project" show HEAD:aidk-plans/p2-required/file-trash.md)"
  [ "$actual" = "$text" ]
  actual="$(origin_refs)"
  [ "$actual" = "$origin_before" ]
}

@test "a take, a wait, a draft and a done, each with the lock held past the limit, are refused in the organizer's words, changing no file, mark or commit" {
  set_lock_wait 1
  printf 'An edit not yet committed.\n' >>"$trash"
  waited="$(lock_wait_note "$ORGANIZER_LOCK_NAME" 1)"
  unlocked="$(refuse_action_unlocked_note)"
  refused="$waited"$'\n'"$unlocked"
  hold_the_lock
  until_holding
  before="$(project_state)"

  run --separate-stderr organizer take file-trash session-1
  [ "$status" -eq 1 ]
  [ "$stderr" = "$refused" ]
  actual="$(project_state)"
  [ "$actual" = "$before" ]

  run --separate-stderr organizer wait file-trash sharing
  [ "$status" -eq 1 ]
  [ "$stderr" = "$refused" ]
  actual="$(project_state)"
  [ "$actual" = "$before" ]

  hand_in $'Something broke.\n# Something broke today'
  run --separate-stderr organizer draft p4-optional new-item session-1 "$input"
  [ "$status" -eq 1 ]
  [ "$stderr" = "$refused" ]
  actual="$(project_state)"
  [ "$actual" = "$before" ]

  run --separate-stderr organizer done file-trash
  [ "$status" -eq 1 ]
  [ "$stderr" = "$refused" ]
  actual="$(project_state)"
  [ "$actual" = "$before" ]
  actual="$(origin_refs)"
  [ "$actual" = "$origin_before" ]
}

@test "a built, a rewrite, a save, a convention, a guidance and a setting, each with the lock held past the limit, are refused in the organizer's words, with no commit" {
  mkdir -p "$project/aidk-conventions" "$project/aidk-guidance"
  printf '# Names\n' >"$project/aidk-conventions/names.md"
  printf '# Cards\n' >"$project/aidk-guidance/cards.md"
  printf '\n## Steps\n\n1. **Bin.** Built 2026-10-01.\n' >>"$trash"
  printf '# The settings\n' >"$project/aidk-config.env"
  set_lock_wait 1
  waited="$(lock_wait_note "$ORGANIZER_LOCK_NAME" 1)"
  unlocked="$(refuse_action_unlocked_note)"
  refused="$waited"$'\n'"$unlocked"
  hold_the_lock
  until_holding
  before="$(project_state)"

  for action in "built file-trash 1" "rewrite file-trash Rewritten" "save Saved file-trash" \
    "convention Approved names" "guidance Approved cards" "setting Set"; do
    read -ra words <<<"$action"
    run --separate-stderr organizer "${words[@]}"
    [ "$status" -eq 1 ]
    [ "$stderr" = "$refused" ]
    actual="$(project_state)"
    [ "$actual" = "$before" ]
  done
}

@test "two actions at once on two briefs each make their commit" {
  # Both wait on a holder, and are let go together.
  set_lock_wait "$LONG_LOCK_WAIT"
  hold_the_lock
  until_holding
  organizer_in_background "$BATS_TEST_TMPDIR/first" wait file-trash sharing
  organizer_in_background "$BATS_TEST_TMPDIR/second" wait search sharing
  until_waiting 2
  let_go
  wait
  first="$(cat "$BATS_TEST_TMPDIR/first")"
  second="$(cat "$BATS_TEST_TMPDIR/second")"
  log="$(git -C "$project" log -2 --format=%s)"
  subjects="$(LC_ALL=C sort <<<"$log")"
  one="$(commit_wait_subject file-trash sharing)"
  other="$(commit_wait_subject search sharing)"
  expected="$(LC_ALL=C sort <<<"$one"$'\n'"$other")"
  [ "$first" -eq 0 ]
  [ "$second" -eq 0 ]
  [ "$subjects" = "$expected" ]
  left="$(git -C "$project" status --porcelain -- aidk-plans)"
  [ -z "$left" ]
  actual="$(origin_refs)"
  [ "$actual" = "$origin_before" ]
}

@test "a free with the lock held is done at once" {
  mark file-trash session-1 "2026-10-04T21:00:00Z"
  set_lock_wait "$LONG_LOCK_WAIT"
  hold_the_lock
  until_holding

  # Cut off at HELPER_DEADLINE, well inside the runner's wait: a free that
  # took the lock would still be waiting for it when cut off, and one that
  # does not has the helpers' time to start and finish on a loaded host.
  run timeout "$HELPER_DEADLINE" "$script" free session-1
  [ "$status" -eq 0 ]
  [ ! -e "$marks/file-trash" ]
}
