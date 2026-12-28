# shellcheck disable=SC2154 # The throwaway project's variables are set by the setup the suite loads.
bats_require_minimum_version 1.5.0

# Behavior test for the commands outside the fence: Claude Code's settings
# name each by its path, so a name that leads to no command leaves a session
# with a command that runs nowhere.

load project

setup() {
  setup_project
  # shellcheck source=../lib/outside-fence.sh
  . "$kit/workplace/lib/outside-fence.sh"
}

@test "each command outside the fence is a file of the kit that runs" {
  [ "${#WORKPLACE_OUTSIDE_FENCE_COMMANDS[@]}" -gt 0 ]
  for name in "${WORKPLACE_OUTSIDE_FENCE_COMMANDS[@]}"; do
    [ -f "$kit/$name" ]
    [ -x "$kit/$name" ]
  done
}
