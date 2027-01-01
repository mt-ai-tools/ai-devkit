bats_require_minimum_version 1.5.0

# Behavior tests for the turn-start hook: the digest and the question rule on
# every turn whatever the prompt, the declared collection named, and the turn
# refused whenever the rules or the shapes did not reach it.

# Every test runs against an empty project of its own unless it says
# otherwise: the hook reads the project's config file, and the project a
# session runs the suite from may well keep one. A private copy of the kit is
# laid as a plain folder into a throwaway git project, and the laid copy's
# hook runs, as the kit serves only the project it lies in; a test may break a
# part of it without touching the real one. The kit's shared readers, its
# workflow and its preset rules and shapes come along, since the injector
# reads them all.
setup() {
  . "$BATS_TEST_DIRNAME/../lib/refusal.sh"
  project="$(cd "$BATS_TEST_TMPDIR" && pwd -P)/project"
  kit="$project/tools/kit"
  git init --quiet "$project"
  mkdir -p "$kit/presets"
  cp -R "$BATS_TEST_DIRNAME/.." "$kit/injector"
  cp -R "$BATS_TEST_DIRNAME/../../lib" "$kit/lib"
  cp -R "$BATS_TEST_DIRNAME/../../workflow" "$kit/workflow"
  cp -R "$BATS_TEST_DIRNAME/../../presets/rules" "$kit/presets/rules"
  cp -R "$BATS_TEST_DIRNAME/../../presets/shapes" "$kit/presets/shapes"
  hook="$kit/injector/hooks/prompt-hook.sh"
}

@test "the digest and the question rule print whatever the prompt reads as" {
  run bash -c "printf '{\"prompt\":\"add the sidebar\"}' | '$hook'"
  [ "$status" -eq 0 ]
  [[ "$output" == *"## Rules and shapes in force"* ]]
  [[ "$output" == *"If this prompt is a question"* ]]
  [[ "$output" == *"- answer-dont-implement — "* ]]
}

@test "the workflow is indexed, before the question rule" {
  run bash -c "printf '{}' | '$hook'"
  [ "$status" -eq 0 ]
  [[ "$output" == *"How work moves, and who decides what, lives in: "* ]]
  [[ "${output#*Read the file for the stage you are in}" == *"If this prompt is a question"* ]]
}

@test "a workflow that cannot be indexed refuses the turn" {
  rm -r "$kit/workflow"
  run --separate-stderr bash -c "printf '{}' | '$hook'"
  [ "$status" -eq 2 ]
  note="$(turn_refused_note)"
  [[ "$stderr" == *"$note"* ]]
}

@test "the project's conventions folder is named when it holds entries" {
  mkdir "$project/aidk-conventions"
  printf '# Spacing\n' >"$project/aidk-conventions/spacing.md"
  run bash -c "printf '{}' | '$hook'"
  [ "$status" -eq 0 ]
  [[ "$output" == *"Written conventions live in: $project/aidk-conventions"* ]]
}

@test "a conventions folder set in the project's config file is the one named" {
  mkdir -p "$project/docs/conventions"
  printf '# Spacing\n' >"$project/docs/conventions/spacing.md"
  printf 'AIDK_CONVENTIONS=docs/conventions\n' >"$project/aidk-config.env"
  run bash -c "printf '{}' | '$hook'"
  [ "$status" -eq 0 ]
  [[ "$output" == *"Written conventions live in: $project/docs/conventions"* ]]
}

@test "a conventions folder set but missing refuses the turn with the config's reason" {
  printf 'AIDK_CONVENTIONS=docs/no-such-folder\n' >"$project/aidk-config.env"
  run --separate-stderr bash -c "printf '{}' | '$hook'"
  [ "$status" -eq 2 ]
  [[ "$stderr" == *"AIDK_CONVENTIONS is set to $project/docs/no-such-folder"* ]]
  note="$(turn_refused_note)"
  [[ "$stderr" == *"$note"* ]]
}

@test "a project without a conventions folder gets no pointer" {
  run bash -c "printf '{}' | '$hook'"
  [ "$status" -eq 0 ]
  [[ "$output" != *"Written conventions live in"* ]]
}

@test "a guidance folder set in the project's config file is the one named" {
  mkdir -p "$project/docs/guidance"
  printf '# Cards\n' >"$project/docs/guidance/cards.md"
  printf 'AIDK_GUIDANCE=docs/guidance\n' >"$project/aidk-config.env"
  run bash -c "printf '{}' | '$hook'"
  [ "$status" -eq 0 ]
  [[ "$output" == *"Written guidance lives in: $project/docs/guidance"* ]]
}

@test "a project without a guidance folder gets no guidance pointer" {
  run bash -c "printf '{}' | '$hook'"
  [ "$status" -eq 0 ]
  [[ "$output" != *"Written guidance lives in"* ]]
}

@test "a missing rules folder refuses the turn" {
  rm -r "$kit/presets"
  run --separate-stderr bash -c "printf '{}' | '$hook'"
  [ "$status" -eq 2 ]
  note="$(no_rules_note "")"
  [[ "$stderr" == *"$note"* ]]
  note="$(turn_refused_note)"
  [[ "$stderr" == *"$note"* ]]
}

@test "a rules folder holding no rule files refuses the turn" {
  rm -r "$kit/presets"
  mkdir -p "$kit/presets/rules"
  printf 'not a rule\n' >"$kit/presets/rules/README.md"
  run --separate-stderr bash -c "printf '{}' | '$hook'"
  [ "$status" -eq 2 ]
  note="$(no_rules_note "$kit/presets/rules")"
  [[ "$stderr" == *"$note"* ]]
  note="$(turn_refused_note)"
  [[ "$stderr" == *"$note"* ]]
}

@test "a missing shapes folder refuses the turn" {
  rm -r "$kit/presets/shapes"
  run --separate-stderr bash -c "printf '{}' | '$hook'"
  [ "$status" -eq 2 ]
  note="$(no_shapes_note "$kit/presets/shapes")"
  [[ "$stderr" == *"$note"* ]]
  note="$(turn_refused_note)"
  [[ "$stderr" == *"$note"* ]]
}

@test "a step that crashes refuses the turn" {
  printf '#!/usr/bin/env bash\nexit 1\n' >"$kit/injector/steps/conventions-pointer.sh"
  run --separate-stderr bash -c "printf '{}' | '$hook'"
  [ "$status" -eq 2 ]
  note="$(turn_refused_note)"
  [[ "$stderr" == *"$note"* ]]
}

@test "a shared reader that cannot be loaded refuses the turn" {
  rm "$kit/lib/readers/collection.sh"
  run --separate-stderr bash -c "printf '{}' | '$hook'"
  [ "$status" -eq 2 ]
  note="$(turn_refused_note)"
  [[ "$stderr" == *"$note"* ]]
}

@test "a missing refusal wording still refuses the turn" {
  rm "$kit/injector/lib/refusal.sh"
  run --separate-stderr bash -c "printf '{}' | '$hook'"
  [ "$status" -eq 2 ]
  [[ "$stderr" == *"Nothing runs until this is fixed."* ]]
}

@test "with no config file the rules are read from the kit's own preset" {
  run bash -c "printf '{}' | '$hook'"
  [ "$status" -eq 0 ]
  [[ "$output" == *"Full text: $kit/presets/rules and $kit/presets/shapes"* ]]
  [[ "$output" == *"- design-for-growth — "* ]]
  [[ "$output" == *"- blocks-not-bundles — "* ]]
}

@test "a rules folder set in the project's config file is the one read" {
  mkdir -p "$project/own-rules"
  printf -- '---\nenforce: [premise]\nsummary: The project'"'"'s own premise.\n---\n# Own\n' >"$project/own-rules/own-premise.md"
  printf 'AIDK_RULES=own-rules\n' >"$project/aidk-config.env"
  run bash -c "printf '{}' | '$hook'"
  [ "$status" -eq 0 ]
  [[ "$output" == *"Full text: $project/own-rules"* ]]
  [[ "$output" == *"- own-premise — The project's own premise."* ]]
  [[ "$output" != *"design-for-growth"* ]]
}

@test "a config file the kit refuses refuses the turn with the config's own reason" {
  . "$BATS_TEST_DIRNAME/../../lib/readers/config.sh"
  printf 'AIDK_RULES=no-such-folder\n' >"$project/aidk-config.env"
  run --separate-stderr bash -c "printf '{}' | '$hook'"
  [ "$status" -eq 2 ]
  note="$(config_path_missing_note 1 AIDK_RULES "$project/no-such-folder")"
  [[ "$stderr" == *"$note"* ]]
  note="$(turn_refused_note)"
  [[ "$stderr" == *"$note"* ]]
  note="$(no_rules_note "")"
  [[ "$stderr" != *"$note"* ]]
}
