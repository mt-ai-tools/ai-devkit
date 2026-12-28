# shellcheck shell=bash
# The kit's commands that run outside the fence: Claude Code's sandbox leaves
# them alone, so they act on the shared folder and the pool, which no other
# shell command of a session reaches.

# Each command, as a path inside the kit. The project's push command runs
# outside the fence too; a setting names it, so it is not held here.
# shellcheck disable=SC2034 # Read by the callers that source this.
WORKPLACE_OUTSIDE_FENCE_COMMANDS=(
  organizer/bin/organizer.sh
  version-control/bin/clean-copy.sh
)
