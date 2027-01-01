bats_require_minimum_version 1.5.0

# Behavior tests for the config reader: the project root found from the kit's
# own place and never from the caller's, no file means the defaults, a setting
# moves one key, every line outside the grammar is refused naming its line, a
# set path must exist while a missing default is only reported, a word setting
# takes only its words, a number setting only a whole number, the file is
# never run, and the shipped example stays equal to the defaults.

# The reader is loaded from a copy of the kit's readers laid as a plain folder
# into a throwaway git project, so `{ai-devkit}` points somewhere a test may
# build folders in without touching the real kit, and the project is the one
# around the laid copy. The tests run from a folder that is not the project
# root, so a path read from the working directory instead of the root shows up
# as a failure.
setup() {
  # Git reads no config but the suite's own: a home of its own for the
  # inherited global level, and no system level.
  export HOME="$BATS_TEST_TMPDIR/home"
  export GIT_CONFIG_NOSYSTEM=1
  export GIT_AUTHOR_NAME=suite GIT_AUTHOR_EMAIL=suite@example.invalid
  export GIT_COMMITTER_NAME=suite GIT_COMMITTER_EMAIL=suite@example.invalid
  top="$(cd "$BATS_TEST_TMPDIR" && pwd -P)"
  mkdir -p "$HOME" "$top/elsewhere"
  project="$top/project"
  kit="$project/tools/kit"
  repository_at "$project"
  lay_kit "$kit"
  # shellcheck source=../readers/config.sh
  . "$kit/lib/readers/config.sh"
  cd "$top/elsewhere" || return
  config="$project/aidk-config.env"
  example="$BATS_TEST_DIRNAME/../../aidk-config.env.example"
  us=$'\037'
}

# A repository at the folder, with one commit.
repository_at() {
  git init --quiet -b main "$1"
  git -C "$1" commit --quiet --allow-empty -m "first"
}

# The kit's readers, copied into the folder given as the kit's root.
lay_kit() {
  mkdir -p "$1/lib"
  cp -R "$BATS_TEST_DIRNAME/../readers" "$1/lib/readers"
}

# The kit as a repository of its own at the folder given, inside the
# repository given, committed there as a sub-repository.
mount_kit() {
  local into="$1" path="$2"
  git init --quiet -b main "$into/$path"
  lay_kit "$into/$path"
  git -C "$into/$path" add lib
  git -C "$into/$path" commit --quiet -m "kit"
  # git warns of a repository added inside another, which is what a pin is.
  git -C "$into" add "$path" 2>/dev/null
  git -C "$into" commit --quiet -m "kit mounted"
}

# The root of the laid kit at the folder given, asked by a shell of its own
# from the caller's folder.
root_of() {
  # shellcheck disable=SC2016 # The inner shell expands its own argument.
  run --separate-stderr bash -c '. "$1/lib/readers/config.sh" && get_project_root' _ "$1"
}

# One key's path, as the laid kit at the folder given reads it in a shell of
# its own, from the caller's folder, with any variables given after the key
# set.
path_of() {
  local laid="$1" key="$2"
  shift 2
  # shellcheck disable=SC2016 # The inner shell expands its own arguments.
  run --separate-stderr env "$@" bash -c '. "$1/lib/readers/config.sh" && get_config_path "$2"' _ "$laid" "$key"
}

answers() {
  [ "$status" -eq 0 ]
  [ "$output" = "$1" ]
  [ -z "$stderr" ]
}

refused_saying() {
  [ "$status" -ne 0 ]
  [ -z "$output" ]
  [ "$stderr" = "$1" ]
}

# A copy of the repository given, in a pool, made by git's own clone; each
# test writes the record beside it. A sub-repository kit, at the path given,
# is cloned into the copy on its own, as the kit's make clones each
# sub-repository, so it holds a .git folder of its own. The copy holds no
# config file, as the project's is not committed.
copy_of() {
  local source="$1" mounted="${2:-}"
  copy="$top/pool/s1"
  record="$copy.record"
  mkdir -p "$top/pool"
  git clone --quiet "$source" "$copy"
  if [ -n "$mounted" ]; then
    rmdir "$copy/$mounted"
    git clone --quiet "$source/$mounted" "$copy/$mounted"
  fi
}

# What every key resolves to with no file, and what each names, spelled out:
# these are the names an operator creates folders by and writes words in, so
# the test pins them rather than reading them back from the reader.
default_values() {
  printf '%s\n' \
    "AIDK_RULES${us}kept$us$kit/presets/rules" \
    "AIDK_SHAPES${us}kept$us$kit/presets/shapes" \
    "AIDK_CONVENTIONS${us}kept$us$project/aidk-conventions" \
    "AIDK_GUIDANCE${us}kept$us$project/aidk-guidance" \
    "AIDK_MEMORY${us}kept$us$project/aidk-memory" \
    "AIDK_PLANS${us}kept$us$project/aidk-plans" \
    "AIDK_REVIEW${us}kept$us$project/aidk-review" \
    "AIDK_ORGANIZER${us}kept$us$project/aidk-organizer" \
    "AIDK_VERSION_CONTROL_COPIES${us}pool$us$project/../aidk-copies" \
    "AIDK_VERSION_CONTROL_AFTER_COPY${us}command$us$project/aidk-after-copy" \
    "AIDK_VERSION_CONTROL_SUB_REPOSITORIES${us}word${us}pinned" \
    "AIDK_WORKPLACE${us}word${us}shared" \
    "AIDK_WORKPLACE_PUSH${us}command$us$kit/version-control/bin/push-main.sh" \
    "AIDK_LOCK_WAIT_SECONDS${us}number${us}30"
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
  [ "${#lines[@]}" -eq 14 ]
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

@test "the root of a kit kept as a plain folder is the repository around it" {
  run get_project_root
  [ "$status" -eq 0 ]
  [ "$output" = "$project" ]
}

@test "the root of a kit mounted as a sub-repository is the repository above it" {
  repository_at "$top/mounted"
  mount_kit "$top/mounted" tools/kit
  root_of "$top/mounted/tools/kit"
  answers "$top/mounted"
}

@test "a kit cloned loose, with no repository above it, is refused" {
  git init --quiet -b main "$top/loose"
  lay_kit "$top/loose"
  git -C "$top/loose" add lib
  git -C "$top/loose" commit --quiet -m "kit"
  note="$(kit_project_no_repository_note "$top/loose")"
  root_of "$top/loose"
  refused_saying "$note"
  path_of "$top/loose" AIDK_PLANS
  refused_saying "$note"
}

@test "neither the caller's folder nor the project variable chooses the project" {
  mkdir "$project/plans"
  printf 'AIDK_PLANS=plans\n' >"$config"
  repository_at "$top/third"
  mkdir "$top/third/third-plans"
  printf 'AIDK_PLANS=third-plans\n' >"$top/third/aidk-config.env"
  cd "$top/third" || return
  path_of "$kit" AIDK_PLANS CLAUDE_PROJECT_DIR="$top/third"
  answers "$project/plans"
}

@test "a sub-repository kit run in a copy reads the settings of the project the copy's record names" {
  repository_at "$top/mounted"
  mount_kit "$top/mounted" tools/kit
  mkdir "$top/mounted/plans"
  printf 'AIDK_PLANS=plans\n' >"$top/mounted/aidk-config.env"
  copy_of "$top/mounted" tools/kit
  [ -d "$copy/tools/kit/.git" ]
  to_copy_record_text "$top/mounted" "" "" s1 >"$record"
  path_of "$copy/tools/kit" AIDK_PLANS
  answers "$top/mounted/plans"
}

@test "a plain-folder kit run in a copy reads the settings of the project the copy's record names" {
  git -C "$project" add tools/kit
  git -C "$project" commit --quiet -m "kit"
  mkdir "$project/plans"
  printf 'AIDK_PLANS=plans\n' >"$config"
  copy_of "$project"
  to_copy_record_text "$project" "" "" s1 >"$record"
  path_of "$copy/tools/kit" AIDK_PLANS
  answers "$project/plans"
}

@test "a kit run in a copy whose record cannot be read is refused" {
  git -C "$project" add tools/kit
  git -C "$project" commit --quiet -m "kit"
  copy_of "$project"
  printf 'holder s1\n' >"$record"
  note="$(kit_project_record_unreadable_note "$record")"
  path_of "$copy/tools/kit" AIDK_PLANS
  refused_saying "$note"
}

@test "a kit run in a copy whose record names no folder is refused" {
  git -C "$project" add tools/kit
  git -C "$project" commit --quiet -m "kit"
  copy_of "$project"
  to_copy_record_text "$top/gone" "" "" s1 >"$record"
  note="$(kit_project_project_missing_note "$record" "$top/gone")"
  path_of "$copy/tools/kit" AIDK_PLANS
  refused_saying "$note"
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

@test "how sessions work is shared by default, and takes spread" {
  run get_config_word AIDK_WORKPLACE
  [ "$status" -eq 0 ]
  [ "$output" = "shared" ]
  printf 'AIDK_WORKPLACE=spread\n' >"$config"
  run get_config_word AIDK_WORKPLACE
  [ "$status" -eq 0 ]
  [ "$output" = "spread" ]
  printf 'AIDK_WORKPLACE=shared\n' >"$config"
  run get_config_word AIDK_WORKPLACE
  [ "$status" -eq 0 ]
  [ "$output" = "shared" ]
}

# Which kept things are texts and which are working folders decides whose
# edits wait for the operator, so each is pinned here rather than read back.
@test "each kept setting is a text or a working folder" {
  for key in AIDK_RULES AIDK_SHAPES AIDK_CONVENTIONS AIDK_GUIDANCE AIDK_MEMORY; do
    run config_kept_role_of "$key"
    [ "$status" -eq 0 ]
    [ "$output" = "text" ]
  done
  for key in AIDK_PLANS AIDK_REVIEW AIDK_ORGANIZER; do
    run config_kept_role_of "$key"
    [ "$status" -eq 0 ]
    [ "$output" = "working-folder" ]
  done
  run config_kept_role_of AIDK_WORKPLACE_PUSH
  [ "$status" -eq 0 ]
  [ -z "$output" ]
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

@test "a number setting takes a whole number" {
  run get_config_number AIDK_LOCK_WAIT_SECONDS
  [ "$status" -eq 0 ]
  [ "$output" = "30" ]
  printf 'AIDK_LOCK_WAIT_SECONDS=0\n' >"$config"
  run get_config_number AIDK_LOCK_WAIT_SECONDS
  [ "$status" -eq 0 ]
  [ "$output" = "0" ]
}

@test "a value that is not a whole number is refused for a number setting, naming line, key and value" {
  for value in soon 1.5 -1 010 30s '{ai-devkit}'; do
    printf '# first\nAIDK_LOCK_WAIT_SECONDS=%s\n' "$value" >"$config"
    run --separate-stderr list_config_values
    [ "$status" -eq 1 ]
    [ -z "$output" ]
    note="$(config_bad_number_note 2 AIDK_LOCK_WAIT_SECONDS "$value")"
    [ "$stderr" = "$note" ]
  done
}

@test "a word is never handed out as a path, nor a path as a word" {
  run --separate-stderr get_config_path AIDK_VERSION_CONTROL_SUB_REPOSITORIES
  [ "$status" -eq 1 ]
  [ -z "$output" ]
  note="$(config_wrong_kind_note AIDK_VERSION_CONTROL_SUB_REPOSITORIES word path)"
  [ "$stderr" = "$note" ]
  run --separate-stderr get_config_word AIDK_VERSION_CONTROL_COPIES
  [ "$status" -eq 1 ]
  [ -z "$output" ]
  note="$(config_wrong_kind_note AIDK_VERSION_CONTROL_COPIES path word)"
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
