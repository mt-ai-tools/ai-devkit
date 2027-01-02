# Waiting in the kit's suites: a test that waits for what another process
# does waits until it holds, and gives up at one deadline shared by every
# suite, so a thing that never happens fails the test rather than hanging the
# suite. Loaded by the suites, never run alone.

# How long, in seconds of the clock, a wait goes on before it gives up.
# Counted in seconds, not tries: on a loaded host a try takes far longer than
# its sleep, and one scan of the processes alone takes seconds, so a count of
# tries would be a budget set by the host's speed.
TEST_WAIT_SECONDS=120

# Runs the command given until it succeeds, pausing the seconds given between
# tries; status 1 once the deadline has passed without it.
wait_until() {
  local pause="$1" deadline=$((SECONDS + TEST_WAIT_SECONDS))
  shift
  until "$@"; do
    [ "$SECONDS" -lt "$deadline" ] || return 1
    sleep "$pause"
  done
}
