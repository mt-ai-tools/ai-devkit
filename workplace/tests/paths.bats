# shellcheck disable=SC2154 # The throwaway project's variables are set by the setup the suite loads.
bats_require_minimum_version 1.5.0

# Behavior tests for the one list of shared and locked paths: which rows a
# project's settings give, what each row's path is and whether its edits
# wait, where the kit's own folder lies, and which paths are in no row. The
# paths are spelled out: the make, the guard and Claude Code's settings all
# take them as they stand.

load project

setup() {
  setup_project
  # shellcheck source=../lib/paths.sh
  . "$BATS_TEST_DIRNAME/../lib/paths.sh"
}

locked_waiting() {
  printf '%s %s %s\n' "$WORKPLACE_LOCKED_PATH" "$WORKPLACE_EDITS_WAIT" "$1"
}

shared_waiting() {
  printf '%s %s %s\n' "$WORKPLACE_SHARED_PATH" "$WORKPLACE_EDITS_WAIT" "$1"
}

shared_free() {
  printf '%s %s %s\n' "$WORKPLACE_SHARED_PATH" "$WORKPLACE_EDITS_FREE" "$1"
}

lists() {
  [ "$status" -eq 0 ]
  [ -z "$stderr" ]
  [ "$output" = "$1" ]
}

# Neither `.mcp.json` nor `CLAUDE.md` stands in the project: each is locked
# all the same. The rules and the shapes lie inside the kit's folder, and so
# does the kit's own push, so none of them is a row of its own.
@test "a project with every setting empty lists the kit, Claude Code's files, the config file and the kept folders" {
  [ ! -e "$project/.mcp.json" ]
  [ ! -e "$project/CLAUDE.md" ]
  expected="$(
    locked_waiting tools/kit
    locked_waiting .claude
    locked_waiting .mcp.json
    locked_waiting CLAUDE.md
    shared_waiting aidk-config.env
    shared_waiting aidk-conventions
    shared_waiting aidk-guidance
    shared_waiting aidk-memory
    shared_free aidk-plans
    shared_free aidk-review
    shared_free aidk-organizer
  )"
  list_paths_of "$kit"
  lists "$expected"
}

@test "a push command set to a file outside the kit's folder is locked, its edits waiting" {
  mkdir -p "$project/scripts"
  touch "$project/scripts/push.sh"
  printf 'AIDK_WORKPLACE_PUSH=scripts/push.sh\n' >"$config"
  expected="$(
    locked_waiting tools/kit
    locked_waiting .claude
    locked_waiting .mcp.json
    locked_waiting CLAUDE.md
    locked_waiting scripts/push.sh
    shared_waiting aidk-config.env
    shared_waiting aidk-conventions
    shared_waiting aidk-guidance
    shared_waiting aidk-memory
    shared_free aidk-plans
    shared_free aidk-review
    shared_free aidk-organizer
  )"
  list_paths_of "$kit"
  lists "$expected"
}

# The kit is reached through a link, so a folder read as the link names it,
# and not where it really lies, would fall outside the project.
@test "a kit mounted as a sub-repository is listed by its real path" {
  rm -rf "$kit"
  mount_kit vendor/agent-kit
  ln -s "$project" "$top/through"
  list_paths_of "$top/through/vendor/agent-kit"
  [ "$status" -eq 0 ]
  row="$(locked_waiting vendor/agent-kit)"
  [ "${lines[0]}" = "$row" ]
}

@test "a kit kept as a plain folder elsewhere in the project is listed by its real path" {
  rm -rf "$kit"
  lay_kit "$project/support/agents/kit"
  ln -s "$project" "$top/through"
  list_paths_of "$top/through/support/agents/kit"
  [ "$status" -eq 0 ]
  row="$(locked_waiting support/agents/kit)"
  [ "${lines[0]}" = "$row" ]
}

@test "a rules folder inside the project is shared and waits; a kept folder outside it and an after-copy command are in no row" {
  mkdir -p "$project/agent-rules" "$top/outside-plans" "$project/scripts"
  touch "$project/scripts/after-copy.sh"
  printf 'AIDK_RULES=agent-rules\nAIDK_PLANS=%s\nAIDK_VERSION_CONTROL_AFTER_COPY=scripts/after-copy.sh\n' "$top/outside-plans" >"$config"
  expected="$(
    locked_waiting tools/kit
    locked_waiting .claude
    locked_waiting .mcp.json
    locked_waiting CLAUDE.md
    shared_waiting aidk-config.env
    shared_waiting agent-rules
    shared_waiting aidk-conventions
    shared_waiting aidk-guidance
    shared_waiting aidk-memory
    shared_free aidk-review
    shared_free aidk-organizer
  )"
  list_paths_of "$kit"
  lists "$expected"
}
