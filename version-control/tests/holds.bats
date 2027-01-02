bats_require_minimum_version 1.5.0

# Behavior tests for holds: a hold made in one step, who and since when read
# back from it, one of several things held under the caller's rule, a
# take-back two takers never both win, and a removal of only the hold given.
# Two takers at once run as two background processes released together.
#
# The parts are loaded from a copy of the kit laid as a plain folder into a
# throwaway git project, so a test hands the lock runner a settings file of
# its own.
setup() {
  # Git reads no config but the suite's own: a home of its own for the
  # inherited global level, and no system level.
  export HOME="$BATS_TEST_TMPDIR/home"
  export GIT_CONFIG_NOSYSTEM=1
  export GIT_AUTHOR_NAME=suite GIT_AUTHOR_EMAIL=suite@example.invalid
  export GIT_COMMITTER_NAME=suite GIT_COMMITTER_EMAIL=suite@example.invalid
  mkdir -p "$HOME"
  project="$BATS_TEST_TMPDIR/project"
  kit="$project/tools/kit"
  git init --quiet -b main "$project"
  git -C "$project" commit --quiet --allow-empty -m first
  mkdir -p "$kit"
  cp -R "$BATS_TEST_DIRNAME/.." "$kit/version-control"
  cp -R "$BATS_TEST_DIRNAME/../../lib" "$kit/lib"
  . "$kit/version-control/lib/hold-text.sh"
  . "$kit/lib/runners/lock.sh"
  . "$kit/version-control/lib/holds.sh"
  holds="$BATS_TEST_TMPDIR/holds"
  locks="$BATS_TEST_TMPDIR/locks"
  gate="$BATS_TEST_TMPDIR/gate"
  mkdir -p "$holds" "$locks" "$gate"
  clock="1700000000 2023-11-14T22:13:20Z"
}

# A holder of a hold's lock that a failed test left waiting is let go, so the
# suite ends; a locks folder a test made unwritable is made writable again, so
# the suite can clear it.
teardown() {
  touch "$BATS_TEST_TMPDIR/let-go"
  chmod u+w "$locks"
  wait
}

# What another process runs under the lock of the hold named one: it waits
# until let_go, then, where a text is given, takes the hold s1 back for it, as
# a take-back in progress does: only where the hold is still s1's.
holds_the_lock_until_let_go() {
  local held
  touch "$BATS_TEST_TMPDIR/holding"
  until [ -e "$BATS_TEST_TMPDIR/let-go" ]; do sleep 0.01; done
  [ -n "$1" ] || return 0
  held="$(read_hold "$holds" one)" || return 0
  [ "$held" = "s1 $clock" ] || return 0
  rm "$holds/one"
  make_hold "$holds" one "$1"
}

# Runs the above in another process, under the lock of the hold named one.
hold_the_lock_of_one() {
  run_under_lock "$locks" one holds_the_lock_until_let_go "$1" &
}

# How long, in seconds of the clock, a helper below waits before it gives up.
# Counted in seconds, not tries: on a loaded host a try takes far longer than
# its sleep, and a count of tries would be a budget set by the host's speed.
HELPER_DEADLINE=120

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

let_go() {
  touch "$BATS_TEST_TMPDIR/let-go"
}

# Runs the command given in the background; its status lands in the file
# named.
in_background() {
  local status_file="$1"
  shift
  (
    status=0
    "$@" || status=$?
    printf '%s\n' "$status" >"$status_file"
  ) &
}

# A rule that lets every standing hold go, and one that lets none go.
lets_go() {
  return 0
}

holds_on() {
  return 1
}

# A rule that writes down what it was called with, then lets the hold go.
writes_down_and_lets_go() {
  printf '%s|%s\n' "$1" "$2" >>"$BATS_TEST_TMPDIR/rule-calls"
}

# Waits until the gate folder holds the number of files given; status 1 after
# HELPER_DEADLINE, so a taker that never arrives fails the test rather than
# hanging it.
wait_at_gate() {
  local count="$1" deadline=$((SECONDS + HELPER_DEADLINE)) files
  while true; do
    files=("$gate"/*)
    [ -e "${files[0]}" ] && [ "${#files[@]}" -ge "$count" ] && return 0
    [ "$SECONDS" -lt "$deadline" ] || return 1
    sleep 0.01
  done
}

# How many takers take back one hold at once. A take-back with neither its
# lock nor its second look at the hold still passed with two takers in each of
# three runs; with eight it failed in each of three. Either alone keeps one winner
# at this timing, so each has a case of its own, with the other taker's state
# laid out by the test.
takers_at_once=8

# A rule that waits until every taker has read the same standing hold and
# judged it, then lets it go: all then take it back at the same moment.
judges_with_the_others() {
  touch "$gate/judged-$BASHPID"
  wait_at_gate "$takers_at_once"
}

# Runs the command given as the taker numbered, once the gate opens; its
# stdout lands in out-<n>, and won-<n> stands where it ended 0.
taker() {
  local n="$1"
  shift
  (
    while [ ! -e "$BATS_TEST_TMPDIR/open" ]; do sleep 0.01; done
    if "$@" >"$BATS_TEST_TMPDIR/out-$n"; then
      touch "$BATS_TEST_TMPDIR/won-$n"
    fi
  ) &
}

# Opens the gate for every taker and waits for all to end.
release_takers() {
  touch "$BATS_TEST_TMPDIR/open"
  wait
}

winners() {
  local won=("$BATS_TEST_TMPDIR"/won-*)
  if [ -e "${won[0]}" ]; then
    printf '%s\n' "${#won[@]}"
  else
    printf '0\n'
  fi
}

# --- A hold made in one step.

@test "a hold is made where none stands, and its text read back" {
  make_hold "$holds" one "s1 $clock"
  run read_hold "$holds" one
  [ "$status" -eq 0 ]
  [ "$output" = "s1 $clock" ]
}

@test "a thing nobody holds reads as free" {
  run read_hold "$holds" one
  [ "$status" -eq 1 ]
  [ -z "$output" ]
}

@test "a hold where one stands fails, and the standing one is kept" {
  make_hold "$holds" one "s1 $clock"
  run make_hold "$holds" one "s2 $clock"
  [ "$status" -eq 1 ]
  held="$(read_hold "$holds" one)"
  [ "$held" = "s1 $clock" ]
}

@test "two takers making one hold at once: one wins, and the hold is the winner's" {
  taker 1 make_hold "$holds" one "s1 $clock"
  taker 2 make_hold "$holds" one "s2 $clock"
  release_takers
  count="$(winners)"
  [ "$count" -eq 1 ]
  held="$(read_hold "$holds" one)"
  if [ -e "$BATS_TEST_TMPDIR/won-1" ]; then
    [ "$held" = "s1 $clock" ]
  else
    [ "$held" = "s2 $clock" ]
  fi
}

@test "a thing named with a slash, a leading dot or a leading dash is never held" {
  for name in ../one sub/one .one -one ""; do
    run make_hold "$holds" "$name" "s1 $clock"
    [ "$status" -eq 1 ]
  done
  left="$(ls -A "$holds")"
  [ -z "$left" ]
  [ ! -e "$BATS_TEST_TMPDIR/one" ]
}

# --- Who and since when, inside the hold.

@test "a hold's text carries its holder, its epoch and its time, then the caller's fields" {
  text="$(to_hold_text s1 "$clock" 4242 apps/one)"
  [ "$text" = "s1 1700000000 2023-11-14T22:13:20Z 4242 apps/one" ]
  holder="$(to_hold_holder "$text")"
  [ "$holder" = s1 ]
  epoch="$(to_hold_epoch "$text")"
  [ "$epoch" = 1700000000 ]
  since="$(to_hold_since "$text")"
  [ "$since" = 2023-11-14T22:13:20Z ]
}

@test "a hold's text with no fields of the caller's ends at its time" {
  text="$(to_hold_text s1 "$clock")"
  [ "$text" = "s1 $clock" ]
}

@test "a hold's text is refused for a holder that is no hold name" {
  for holder in "" -s1 .s1 s/1 "s 1" $'s1\n'; do
    run to_hold_text "$holder" "$clock"
    [ "$status" -eq 1 ]
    [ -z "$output" ]
  done
}

@test "a hold's text is refused for a clock reading of another shape" {
  for reading in "" 1700000000 "x 2023-11-14T22:13:20Z" "1700000000 2023-11-14 22:13:20"; do
    run to_hold_text s1 "$reading"
    [ "$status" -eq 1 ]
    [ -z "$output" ]
  done
}

@test "a hold's text is refused for a field of the caller's that is empty or holds a space or a line break" {
  for field in "" "a b" $'a\nb' $'a\tb'; do
    run to_hold_text s1 "$clock" ok "$field"
    [ "$status" -eq 1 ]
    [ -z "$output" ]
  done
}

@test "the clock's reading has the shape a hold's text takes, and is now" {
  reading="$(read_hold_clock)"
  text="$(to_hold_text s1 "$reading")"
  epoch="$(to_hold_epoch "$text")"
  now="$(date +%s)"
  [ $((now - epoch)) -le 5 ]
}

@test "a hold older than the seconds given counts as older; one at or under them does not" {
  is_hold_older_than "s1 $clock" 1700000061 60
  run is_hold_older_than "s1 $clock" 1700000060 60
  [ "$status" -eq 1 ]
  run is_hold_older_than "s1 $clock" 1700000001 60
  [ "$status" -eq 1 ]
}

@test "a hold whose text carries no epoch counts as older" {
  is_hold_older_than "s1 never 2023-11-14T22:13:20Z" 1700000000 60
}

# --- One of several named things, under the caller's rule.

@test "a free thing is held before any standing hold is judged" {
  make_hold "$holds" one "s1 $clock"
  run hold_one_of "$holds" "$locks" "s2 $clock" writes_down_and_lets_go one two
  [ "$status" -eq 0 ]
  [ "$output" = two ]
  held="$(read_hold "$holds" one)"
  [ "$held" = "s1 $clock" ]
  [ ! -e "$BATS_TEST_TMPDIR/rule-calls" ]
}

@test "with every thing held, the rule is called with the name and the standing text, and the one it lets go is taken" {
  make_hold "$holds" one "s1 $clock"
  run hold_one_of "$holds" "$locks" "s2 $clock" writes_down_and_lets_go one
  [ "$status" -eq 0 ]
  [ "$output" = one ]
  held="$(read_hold "$holds" one)"
  [ "$held" = "s2 $clock" ]
  calls="$(cat "$BATS_TEST_TMPDIR/rule-calls")"
  [ "$calls" = "one|s1 $clock" ]
}

@test "with every thing held and the rule letting none go, nothing is taken" {
  make_hold "$holds" one "s1 $clock"
  make_hold "$holds" two "s3 $clock"
  run hold_one_of "$holds" "$locks" "s2 $clock" holds_on one two
  [ "$status" -eq 1 ]
  [ -z "$output" ]
  first="$(read_hold "$holds" one)"
  second="$(read_hold "$holds" two)"
  [ "$first" = "s1 $clock" ]
  [ "$second" = "s3 $clock" ]
}

@test "two takers at once with two free things each hold a different one" {
  taker 1 hold_one_of "$holds" "$locks" "s1 $clock" holds_on one two
  taker 2 hold_one_of "$holds" "$locks" "s2 $clock" holds_on one two
  release_takers
  count="$(winners)"
  [ "$count" -eq 2 ]
  first="$(cat "$BATS_TEST_TMPDIR/out-1")"
  second="$(cat "$BATS_TEST_TMPDIR/out-2")"
  [ "$first" != "$second" ]
  held="$(read_hold "$holds" "$first")"
  [ "$held" = "s1 $clock" ]
  held="$(read_hold "$holds" "$second")"
  [ "$held" = "s2 $clock" ]
}

# --- A take-back two takers cannot both win.

@test "a standing hold is taken back for the fresh text" {
  make_hold "$holds" one "s1 $clock"
  take_back_hold "$holds" "$locks" one "s1 $clock" "s2 $clock"
  held="$(read_hold "$holds" one)"
  [ "$held" = "s2 $clock" ]
}

@test "a take-back of a hold that is no longer the one given fails, and the hold stands" {
  make_hold "$holds" one "s3 $clock"
  run take_back_hold "$holds" "$locks" one "s1 $clock" "s2 $clock"
  [ "$status" -eq 1 ]
  held="$(read_hold "$holds" one)"
  [ "$held" = "s3 $clock" ]
}

@test "a take-back started while another process holds the lock and makes the hold anew under it fails once the lock is free, and the other's hold stands" {
  make_hold "$holds" one "s1 $clock"
  hold_the_lock_of_one "s3 $clock"
  until_holding
  in_background "$BATS_TEST_TMPDIR/taken" take_back_hold "$holds" "$locks" one "s1 $clock" "s2 $clock"
  sleep 0.3
  let_go
  wait
  taken="$(cat "$BATS_TEST_TMPDIR/taken")"
  [ "$taken" -eq 1 ]
  held="$(read_hold "$holds" one)"
  [ "$held" = "s3 $clock" ]
}

@test "takers at once taking back one standing hold: one wins, and the hold is the winner's" {
  make_hold "$holds" one "s0 $clock"
  for n in $(seq "$takers_at_once"); do
    taker "$n" hold_one_of "$holds" "$locks" "s$n $clock" judges_with_the_others one
  done
  release_takers
  count="$(winners)"
  [ "$count" -eq 1 ]
  won=("$BATS_TEST_TMPDIR"/won-*)
  held="$(read_hold "$holds" one)"
  [ "$held" = "s${won[0]##*-} $clock" ]
}

# --- Removal only of the hold given.

@test "the hold given is removed, and the thing is free again" {
  make_hold "$holds" one "s1 $clock"
  remove_hold "$holds" "$locks" one "s1 $clock"
  run read_hold "$holds" one
  [ "$status" -eq 1 ]
}

@test "a hold taken back by another is left standing by the removal of the old one" {
  make_hold "$holds" one "s2 $clock"
  remove_hold "$holds" "$locks" one "s1 $clock"
  held="$(read_hold "$holds" one)"
  [ "$held" = "s2 $clock" ]
}

@test "a removal of a free thing ends 0 and makes nothing" {
  remove_hold "$holds" "$locks" one "s1 $clock"
  run read_hold "$holds" one
  [ "$status" -eq 1 ]
}

@test "a removal started while a take-back holds the lock leaves the hold the take-back made once the lock is free" {
  make_hold "$holds" one "s1 $clock"
  hold_the_lock_of_one "s2 $clock"
  until_holding
  in_background "$BATS_TEST_TMPDIR/removed" remove_hold "$holds" "$locks" one "s1 $clock"
  sleep 0.3
  let_go
  wait
  removed="$(cat "$BATS_TEST_TMPDIR/removed")"
  [ "$removed" -eq 0 ]
  held="$(read_hold "$holds" one)"
  [ "$held" = "s2 $clock" ]
}

# --- Refused locks.

@test "a take-back and a removal, each with the lock held past the limit, fail, and the hold stands" {
  make_hold "$holds" one "s1 $clock"
  hold_the_lock_of_one ""
  until_holding
  printf 'AIDK_LOCK_WAIT_SECONDS=1\n' >"$project/aidk-config.env"
  run take_back_hold "$holds" "$locks" one "s1 $clock" "s2 $clock"
  [ "$status" -eq 1 ]
  run remove_hold "$holds" "$locks" one "s1 $clock"
  [ "$status" -eq 1 ]
  held="$(read_hold "$holds" one)"
  [ "$held" = "s1 $clock" ]
}

@test "a take-back and a removal with a locks folder that cannot be written fail, and the hold stands" {
  make_hold "$holds" one "s1 $clock"
  chmod a-w "$locks"
  run take_back_hold "$holds" "$locks" one "s1 $clock" "s2 $clock"
  [ "$status" -eq 1 ]
  run remove_hold "$holds" "$locks" one "s1 $clock"
  [ "$status" -eq 1 ]
  held="$(read_hold "$holds" one)"
  [ "$held" = "s1 $clock" ]
}
