# shellcheck disable=SC2154 # The throwaway project's variables are set by the setup the suite loads.
bats_require_minimum_version 1.5.0

# Behavior test for Claude Code's own files: the ones a shell command may not
# write in a copy are the two that could loosen the fence, spelled out as
# Claude Code names them.

load project

setup() {
  setup_project
  # shellcheck source=../lib/claude-files.sh
  . "$kit/workplace/lib/claude-files.sh"
}

@test "a shell command may not write .claude or .mcp.json in a copy" {
  run list_shell_denied_claude_files
  [ "$status" -eq 0 ]
  [ "$output" = $'.claude\n.mcp.json' ]
}
