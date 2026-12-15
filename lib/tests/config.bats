bats_require_minimum_version 1.5.0

# Behavior tests for the config reader: no file means the defaults, a setting
# moves one key, every line outside the grammar is refused naming its line, a
# set path must exist while a missing default is only reported, a word setting
# takes only its words, the file is never run, and the shipped example stays
# equal to the defaults.

# The reader is loaded from a private copy of the kit, so `{ai-devkit}` points
# somewhere a test may build folders in without touching the real kit. The
# tests run from a folder that is not the project root, so a path read from
# the working directory instead of the root shows up as a failure.
setup() {
  kit="$BATS_TEST_TMPDIR/kit"
  mkdir -p "$kit/lib"
  cp -r "$BATS_TEST_DIRNAME/../readers" "$kit/lib/readers"
  # shellcheck source=../readers/config.sh
  . "$kit/lib/readers/config.sh"
  kit="$(cd "$kit" && pwd)"
  project="$BATS_TEST_TMPDIR/project"
  mkdir "$project"
  export CLAUDE_PROJECT_DIR="$project"
  mkdir "$BATS_TEST_TMPDIR/elsewhere"
  cd "$BATS_TEST_TMPDIR/elsewhere" || return
  config="$project/aidk-config.env"
  example="$BATS_TEST_DIRNAME/../../aidk-config.env.example"
  us=$'\037'
}

# What every key resolves to with no file, and what each names, spelled out:
# these are the names an operator creates folders by and writes words in, so
# the test pins them rather than reading them back from the reader.
default_values() {
  printf '%s\n' \
    "AIDK_RULES${us}kept$us$kit/presets/rules" \
    "AIDK_SHAPES${us}kept$us$kit/presets/shapes" \
    "AIDK_CONVENTIONS${us}kept$us$project/aidk-conventions" \
    "AIDK_PLANS${us}kept$us$project/aidk-plans" \
    "AIDK_REVIEW${us}kept$us$project/aidk-review" \
    "AIDK_ORGANIZER${us}kept$us$project/aidk-organizer" \
    "AIDK_CLEAN_COPY${us}command$us$project/aidk-clean-copy" \
    "AIDK_VERSION_CONTROL_COPIES${us}pool$us$project/../aidk-copies" \
    "AIDK_VERSION_CONTROL_AFTER_COPY${us}command$us$project/aidk-after-copy" \
    "AIDK_VERSION_CONTROL_SUB_REPOSITORIES${us}word${us}pinned"
}

@test "no file means every key is its default" {
  run list_config_values
  [ "$status" -eq 0 ]
  values="$(default_values)"
  [ "$output" = "$values" ]
}

# No folder is made first: the example sets nothing until a line is
# uncommented, so a copy made as told never asks for folders to exist.
@test "the example copied unchanged reads the same as no file" {
  cp "$example" "$config"
  run list_config_values
  [ "$status" -eq 0 ]
  values="$(default_values)"
  [ "$output" = "$values" ]
}

@test "the example's commented settings are the reader's defaults" {
  run sed -n 's/^# \(AIDK_[A-Z0-9_]*=\)/\1/p' "$example"
  [ "$status" -eq 0 ]
  defaults="$(list_config_defaults)"
  [ "$output" = "$defaults" ]
}

@test "the example sets nothing until a line is uncommented" {
  run grep -c -E '^[^#[:space:]]' "$example"
  [ "$output" = "0" ]
}

@test "a plain path is read from the project root, the rest keep their defaults" {
  mkdir -p "$project/docs/agent-rules"
  printf 'AIDK_RULES=docs/agent-rules\n' >"$config"
  run list_config_values
  [ "$status" -eq 0 ]
  [ "${lines[0]}" = "AIDK_RULES${us}kept$us$project/docs/agent-rules" ]
  [ "${lines[1]}" = "AIDK_SHAPES${us}kept$us$kit/presets/shapes" ]
  [ "${#lines[@]}" -eq 10 ]
}

@test "a path beginning with a slash is taken as written" {
  mkdir "$BATS_TEST_TMPDIR/shared-conventions"
  printf 'AIDK_CONVENTIONS=%s\n' "$BATS_TEST_TMPDIR/shared-conventions" >"$config"
  run get_config_path AIDK_CONVENTIONS
  [ "$status" -eq 0 ]
  [ "$output" = "$BATS_TEST_TMPDIR/shared-conventions" ]
}

@test "the kit token is where the kit sits" {
  mkdir -p "$kit/elsewhere/rules"
  printf 'AIDK_RULES={ai-devkit}/elsewhere/rules\n' >"$config"
  run get_config_path AIDK_RULES
  [ "$status" -eq 0 ]
  [ "$output" = "$kit/elsewhere/rules" ]
}

@test "with no project variable, the working directory is the root" {
  unset CLAUDE_PROJECT_DIR
  cd "$project"
  run get_config_path AIDK_PLANS
  [ "$status" -eq 0 ]
  [ "$output" = "$project/aidk-plans" ]
}

# A copy of the project, holding a copy of the kit and no config file, with
# the record given beside it; the reader is then run from the copy's kit, in
# the copy, with no project variable, as a session's shell runs a kit command.
make_copy_of_project() {
  copy="$(cd "$BATS_TEST_TMPDIR" && pwd -P)/pool/sessions/s1"
  mkdir -p "$copy/.git" "$copy/tools/ai-devkit/lib"
  cp -r "$kit/lib/readers" "$copy/tools/ai-devkit/lib/readers"
  record="$(copy_record_path "$copy")"
}

run_in_copy() {
  # shellcheck disable=SC2016 # The copy's own bash expands these, not the test.
  run --separate-stderr env -u CLAUDE_PROJECT_DIR bash -c '. "$1/tools/ai-devkit/lib/readers/config.sh" && cd "$1" && get_config_path AIDK_PLANS' _ "$copy"
}

@test "a kit run in a copy reads the settings of the project the copy's record names" {
  mkdir "$project/plans"
  printf 'AIDK_PLANS=plans\n' >"$config"
  make_copy_of_project
  to_copy_record_text "$project" "" "" s1 >"$record"
  run_in_copy
  [ "$status" -eq 0 ]
  [ "$output" = "$project/plans" ]
}

@test "a kit run in a copy whose record cannot be read is refused" {
  make_copy_of_project
  printf 'holder s1\n' >"$record"
  run_in_copy
  [ "$status" -eq 1 ]
  [ -z "$output" ]
  note="$(config_copy_record_unreadable_note "$record")"
  [ "$stderr" = "$note" ]
}

@test "a kit run in a copy whose record names no folder is refused" {
  make_copy_of_project
  to_copy_record_text "$BATS_TEST_TMPDIR/gone" "" "" s1 >"$record"
  run_in_copy
  [ "$status" -eq 1 ]
  [ -z "$output" ]
  note="$(config_copy_project_missing_note "$record" "$BATS_TEST_TMPDIR/gone")"
  [ "$stderr" = "$note" ]
}

@test "comments and blank lines are skipped, and still counted" {
  mkdir "$project/plans"
  printf '# where the plans are\n\nAIDK_PLANS=plans\n# what follows is wrong\nAIDK_TYPO=x\n' >"$config"
  run --separate-stderr list_config_values
  [ "$status" -eq 1 ]
  note="$(config_unknown_key_note 5 AIDK_TYPO)"
  [ "$stderr" = "$note" ]
  printf '# where the plans are\n\nAIDK_PLANS=plans\n' >"$config"
  run get_config_path AIDK_PLANS
  [ "$status" -eq 0 ]
  [ "$output" = "$project/plans" ]
}

@test "a last line with no line ending is read" {
  mkdir "$project/plans"
  printf 'AIDK_PLANS=plans' >"$config"
  run get_config_path AIDK_PLANS
  [ "$status" -eq 0 ]
  [ "$output" = "$project/plans" ]
}

@test "an unknown key is refused, naming its line" {
  printf '\nAIDK_RULEZ=rules\n' >"$config"
  run --separate-stderr list_config_values
  [ "$status" -eq 1 ]
  [ -z "$output" ]
  note="$(config_unknown_key_note 2 AIDK_RULEZ)"
  [ "$stderr" = "$note" ]
}

@test "an unknown token is refused, naming the token" {
  printf 'AIDK_PLANS={root}/plans\n' >"$config"
  run --separate-stderr list_config_values
  [ "$status" -eq 1 ]
  note="$(config_unknown_token_note 1 AIDK_PLANS '{root}')"
  [ "$stderr" = "$note" ]
  printf 'AIDK_PLANS={ai-devkit/plans\n' >"$config"
  run --separate-stderr list_config_values
  [ "$status" -eq 1 ]
  note="$(config_unknown_token_note 1 AIDK_PLANS '{ai-devkit/plans')"
  [ "$stderr" = "$note" ]
}

@test "a line that is not a setting is refused, naming its line" {
  for line in 'AIDK_PLANS' '=plans' '  # an indented comment'; do
    printf '# first\n%s\n' "$line" >"$config"
    run --separate-stderr list_config_values
    [ "$status" -eq 1 ]
    note="$(config_not_a_setting_note 2)"
    [ "$stderr" = "$note" ]
  done
}

@test "a key outside the grammar is refused, naming it" {
  for key in 'aidk_plans' 'export AIDK_PLANS' 'AIDK_PLANS ' 'AIDK-PLANS'; do
    printf '%s=plans\n' "$key" >"$config"
    run --separate-stderr list_config_values
    [ "$status" -eq 1 ]
    note="$(config_bad_key_note 1 "$key")"
    [ "$stderr" = "$note" ]
  done
}

@test "an empty or padded value is refused" {
  printf 'AIDK_PLANS=\n' >"$config"
  run --separate-stderr list_config_values
  [ "$status" -eq 1 ]
  note="$(config_empty_value_note 1 AIDK_PLANS)"
  [ "$stderr" = "$note" ]
  for value in ' plans' 'plans ' $'plans\r'; do
    printf 'AIDK_PLANS=%s\n' "$value" >"$config"
    run --separate-stderr list_config_values
    [ "$status" -eq 1 ]
    note="$(config_padded_value_note 1 AIDK_PLANS)"
    [ "$stderr" = "$note" ]
  done
}

@test "a value spelled for a shell is refused, and never run" {
  marker="$BATS_TEST_TMPDIR/marker"
  for value in "\$(touch $marker)" "\`touch $marker\`" "\"plans\"" "'plans'" "\$HOME/plans" 'plans\ dir'; do
    printf 'AIDK_PLANS=%s\n' "$value" >"$config"
    run --separate-stderr list_config_values
    [ "$status" -eq 1 ]
    note="$(config_shell_value_note 1 AIDK_PLANS)"
    [ "$stderr" = "$note" ]
  done
  # shellcheck disable=SC2016 # The file holds these as text, which the reader must never run.
  printf '$(touch %s)\n`touch %s`\n' "$marker" "$marker" >"$config"
  run list_config_values
  [ "$status" -eq 1 ]
  [ ! -e "$marker" ]
}

@test "a key set twice is refused, naming both lines" {
  mkdir "$project/plans" "$project/other-plans"
  printf 'AIDK_PLANS=plans\n\nAIDK_PLANS=other-plans\n' >"$config"
  run --separate-stderr list_config_values
  [ "$status" -eq 1 ]
  note="$(config_key_twice_note 3 AIDK_PLANS 1)"
  [ "$stderr" = "$note" ]
}

@test "a set path that does not exist is refused, naming key and path" {
  printf 'AIDK_CONVENTIONS=convetions\n' >"$config"
  run --separate-stderr list_config_values
  [ "$status" -eq 1 ]
  [ -z "$output" ]
  note="$(config_path_missing_note 1 AIDK_CONVENTIONS "$project/convetions")"
  [ "$stderr" = "$note" ]
}

@test "a default whose folder is missing is reported, not refused" {
  run --separate-stderr get_config_path AIDK_CONVENTIONS
  [ "$status" -eq 0 ]
  [ -z "$stderr" ]
  [ "$output" = "$project/aidk-conventions" ]
  [ ! -e "$output" ]
}

@test "the pool and the after-copy command are read as paths" {
  mkdir "$BATS_TEST_TMPDIR/copies"
  printf 'AIDK_VERSION_CONTROL_COPIES=%s\nAIDK_VERSION_CONTROL_AFTER_COPY=bin/after-copy.sh\n' "$BATS_TEST_TMPDIR/copies" >"$config"
  mkdir "$project/bin"
  touch "$project/bin/after-copy.sh"
  run get_config_path AIDK_VERSION_CONTROL_COPIES
  [ "$status" -eq 0 ]
  [ "$output" = "$BATS_TEST_TMPDIR/copies" ]
  run get_config_path AIDK_VERSION_CONTROL_AFTER_COPY
  [ "$status" -eq 0 ]
  [ "$output" = "$project/bin/after-copy.sh" ]
}

@test "a word setting takes each of its words" {
  run get_config_word AIDK_VERSION_CONTROL_SUB_REPOSITORIES
  [ "$status" -eq 0 ]
  [ "$output" = "pinned" ]
  printf 'AIDK_VERSION_CONTROL_SUB_REPOSITORIES=default-branch\n' >"$config"
  run get_config_word AIDK_VERSION_CONTROL_SUB_REPOSITORIES
  [ "$status" -eq 0 ]
  [ "$output" = "default-branch" ]
  printf 'AIDK_VERSION_CONTROL_SUB_REPOSITORIES=pinned\n' >"$config"
  run get_config_word AIDK_VERSION_CONTROL_SUB_REPOSITORIES
  [ "$status" -eq 0 ]
  [ "$output" = "pinned" ]
}

@test "a word a setting does not take is refused, naming line, key and words" {
  for value in main Pinned 'pinned default-branch' '{ai-devkit}'; do
    printf '# first\nAIDK_VERSION_CONTROL_SUB_REPOSITORIES=%s\n' "$value" >"$config"
    run --separate-stderr list_config_values
    [ "$status" -eq 1 ]
    [ -z "$output" ]
    note="$(config_bad_word_note 2 AIDK_VERSION_CONTROL_SUB_REPOSITORIES "$value" 'pinned, default-branch')"
    [ "$stderr" = "$note" ]
  done
}

@test "a word is never handed out as a path, nor a path as a word" {
  run --separate-stderr get_config_path AIDK_VERSION_CONTROL_SUB_REPOSITORIES
  [ "$status" -eq 1 ]
  [ -z "$output" ]
  note="$(config_word_not_path_note AIDK_VERSION_CONTROL_SUB_REPOSITORIES)"
  [ "$stderr" = "$note" ]
  run --separate-stderr get_config_word AIDK_VERSION_CONTROL_COPIES
  [ "$status" -eq 1 ]
  [ -z "$output" ]
  note="$(config_path_not_word_note AIDK_VERSION_CONTROL_COPIES)"
  [ "$stderr" = "$note" ]
}

@test "a key the kit does not read cannot be asked for as a word" {
  run --separate-stderr get_config_word AIDK_NOTHING
  [ "$status" -eq 1 ]
  note="$(config_unasked_key_note AIDK_NOTHING)"
  [ "$stderr" = "$note" ]
}

@test "something at the file's place that is not a file is refused" {
  mkdir "$config"
  run --separate-stderr list_config_values
  [ "$status" -eq 1 ]
  note="$(config_unreadable_note "$config")"
  [ "$stderr" = "$note" ]
}

@test "one key's path is handed back alone" {
  mkdir "$project/plans"
  printf 'AIDK_PLANS=plans\n' >"$config"
  run get_config_path AIDK_PLANS
  [ "$status" -eq 0 ]
  [ "$output" = "$project/plans" ]
}

@test "one key is refused when the file is wrong about another" {
  printf 'AIDK_REVIEW=revew\n' >"$config"
  run --separate-stderr get_config_path AIDK_CONVENTIONS
  [ "$status" -eq 1 ]
  [ -z "$output" ]
  note="$(config_path_missing_note 1 AIDK_REVIEW "$project/revew")"
  [ "$stderr" = "$note" ]
}

@test "a key the kit does not read cannot be asked for" {
  run --separate-stderr get_config_path AIDK_NOTHING
  [ "$status" -eq 1 ]
  note="$(config_unasked_key_note AIDK_NOTHING)"
  [ "$stderr" = "$note" ]
}

@test "one line parses to its setting, or to nothing for a comment" {
  run parse_config_line 4 'AIDK_PLANS={ai-devkit}/plans'
  [ "$status" -eq 0 ]
  [ "$output" = "AIDK_PLANS$us{ai-devkit}/plans" ]
  run parse_config_line 4 '# a comment'
  [ "$status" -eq 0 ]
  [ -z "$output" ]
  run --separate-stderr parse_config_line 4 'AIDK_PLANS'
  [ "$status" -eq 1 ]
  note="$(config_not_a_setting_note 4)"
  [ "$stderr" = "$note" ]
}

@test "the text parses to its settings in order, numbered by line" {
  run parse_config_settings <<<$'# c\nAIDK_REVIEW=n\nAIDK_PLANS=p'
  [ "$status" -eq 0 ]
  [ "$output" = "2${us}AIDK_REVIEW${us}n"$'\n'"3${us}AIDK_PLANS${us}p" ]
  run --separate-stderr parse_config_settings <<<$'AIDK_REVIEW=n\nAIDK_REVIEW=m'
  [ "$status" -eq 1 ]
  note="$(config_key_twice_note 2 AIDK_REVIEW 1)"
  [ "$stderr" = "$note" ]
}

@test "a value resolves against the kit and the root" {
  run resolve_config_value '{ai-devkit}/presets/rules' /kit /project
  [ "$output" = "/kit/presets/rules" ]
  run resolve_config_value 'aidk-plans' /kit /project
  [ "$output" = "/project/aidk-plans" ]
  run resolve_config_value '/srv/plans' /kit /project
  [ "$output" = "/srv/plans" ]
}
