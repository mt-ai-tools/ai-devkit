bats_require_minimum_version 1.5.0

# Behavior tests for the shell-write question: a command that may write into
# a place the settings guard is asked about, whether it spells the place or
# runs inside it; reads, writes elsewhere and redirects into /dev/null pass
# silently; settings that cannot be read ask.

setup() {
  hook="$BATS_TEST_DIRNAME/../hooks/shell-write-hook.sh"
  project="$BATS_TEST_TMPDIR/project"
  mkdir -p "$project/.claude" "$project/tools/kit"
  printf '%s' '{"permissions":{"ask":["Edit(./tools/kit/**)","Bash(rm *)"]}}' >"$project/.claude/settings.json"
}

# The before-tool event for the command given, run from the folder given
# (the project by default); the hook's answer is the output.
shell() {
  local event
  event="$(jq -n --arg command "$1" --arg cwd "${2:-$project}" \
    '{hook_event_name: "PreToolUse", tool_name: "Bash", cwd: $cwd, tool_input: {command: $command}}')"
  # shellcheck disable=SC2016 # The inner bash expands its own arguments.
  run --separate-stderr env CLAUDE_PROJECT_DIR="$project" bash -c 'printf "%s" "$1" | "$2"' _ "$event" "$hook"
}

asked() {
  local decision
  [ "$status" -eq 0 ]
  decision="$(jq -r .hookSpecificOutput.permissionDecision <<<"$output")"
  [ "$decision" = "ask" ]
}

silent() {
  [ "$status" -eq 0 ]
  [ -z "$output" ]
}

@test "an in-place edit of a guarded file is asked about" {
  shell "sed -i 's/a/b/' tools/kit/rule.md"
  asked
  reason="$(jq -r .hookSpecificOutput.permissionDecisionReason <<<"$output")"
  [[ "$reason" == *"tools/kit"* ]]
}

@test "a redirect into a guarded file by its full path is asked about" {
  shell "printf x >> $project/tools/kit/rule.md"
  asked
}

@test "a write from inside a guarded folder is asked about" {
  shell "rm rule.md" "$project/tools/kit/presets"
  asked
}

@test "a patch applied in a guarded folder is asked about" {
  shell "git -C tools/kit apply fix.patch"
  asked
}

@test "reading a guarded file passes silently" {
  shell "sed -n 1,5p tools/kit/rule.md 2>/dev/null | grep -c x >&2"
  silent
}

@test "a write elsewhere passes silently" {
  shell "printf x > notes.md; cp a b"
  silent
}

@test "settings that cannot be read ask" {
  rm "$project/.claude/settings.json"
  shell "mv a b"
  asked
}
