# Waiting in the kit's suites. A test that waits for what another process
# does tries again until it holds. Every suite gives up at one shared
# deadline, the suites' wait deadline. A thing that never happens then fails
# its test rather than hanging the suite. The suites load this file; nothing
# runs it alone.

# The suites' wait deadline: how long, in seconds of the clock, a wait goes
# on before it gives up. The wait counts seconds, not tries. On a loaded host
# a try takes far longer than its sleep. A test's one scan of the processes
# can alone take seconds. A count of tries would let the host's speed set the
# budget.
TEST_WAIT_SECONDS=120

# Runs the command given until it succeeds, pausing the seconds given between
# tries; status 1 once the suites' wait deadline has passed without it.
run_until_deadline() {
  local pause="$1" deadline=$((SECONDS + TEST_WAIT_SECONDS))
  shift
  until "$@"; do
    [ "$SECONDS" -lt "$deadline" ] || return 1
    sleep "$pause"
  done
}
