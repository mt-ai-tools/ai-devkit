# shellcheck disable=SC2154 # The throwaway project's variables are set by the setup the suite loads.
bats_require_minimum_version 1.5.0

# Behavior tests for a brief's steps: its Steps section read alone, and a file
# that cannot be read refused, never read as having none.

load project

setup() {
  setup_project
  # shellcheck source=../lib/steps.sh
  . "$lib/steps.sh"
}

@test "a brief's steps are read from its Steps section alone, and a file that cannot be read is refused, never read as having none" {
  brief p2-required stepped "Stepped." "[]" "[aidk-plans]" "[]"
  printf '\n## Steps\n\n1. The step.\n\n## After\n\nNot a step.\n' >>"$plans/p2-required/stepped.md"
  run --separate-stderr read_steps_section "$plans/p2-required/stepped.md"
  [ "$status" -eq 0 ]
  [ "$output" = $'\n1. The step.' ]
  chmod 000 "$plans/p2-required/stepped.md"
  run --separate-stderr read_steps_section "$plans/p2-required/stepped.md"
  chmod u+rw "$plans/p2-required/stepped.md"
  [ "$status" -ne 0 ]
  [ -z "$output" ]
}
