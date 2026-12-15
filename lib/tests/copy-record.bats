bats_require_minimum_version 1.5.0

# Behavior tests for the record beside a copy: a record read back with each
# of its lines, and every record outside the grammar refused whole.

setup() {
  # shellcheck source=../readers/copy-record.sh
  . "$BATS_TEST_DIRNAME/../readers/copy-record.sh"
  copy="$(cd "$BATS_TEST_TMPDIR" && pwd -P)/copies/c1"
  mkdir -p "$copy"
}

@test "a record reads back with each of its lines" {
  changed=$'0123abcd notes.txt\ngone mods/one/a file.txt'
  run to_copy_record_text /srv/project "4242 987654" "$changed" s1 s2
  [ "$status" -eq 0 ]
  text="$output"
  run copy_record_project "$text"
  [ "$output" = /srv/project ]
  run copy_record_holders "$text"
  [ "$output" = $'s1\ns2' ]
  run copy_record_program "$text"
  [ "$output" = "4242 987654" ]
  run copy_record_changed "$text"
  [ "$output" = "$changed" ]
}

@test "a record with no program and no changed files names none" {
  run to_copy_record_text /srv/project "" "" s1
  [ "$status" -eq 0 ]
  text="$output"
  run copy_record_program "$text"
  [ -z "$output" ]
  run copy_record_changed "$text"
  [ -z "$output" ]
  run copy_record_holders "$text"
  [ "$output" = s1 ]
}

@test "a record outside the grammar is refused whole" {
  for text in \
    "holder s1" \
    $'project /srv/a\nproject /srv/b\nholder s1' \
    $'project srv/project\nholder s1' \
    "project /srv/project" \
    $'project /srv/project\nholder s 1' \
    $'project /srv/project\nholder s1\nprogram 4242' \
    $'project /srv/project\nholder s1\nprogram 4242 x' \
    $'project /srv/project\nholder s1\nprogram 1 2\nprogram 3 4' \
    $'project /srv/project\nholder s1\nchanged gone' \
    $'project /srv/project\nholder s1\nowner s1' \
    $'project /srv/project\n\nholder s1' \
    ""; do
    run is_copy_record_text "$text"
    [ "$status" -eq 1 ]
  done
}

@test "a value that would not read back as written is refused" {
  run to_copy_record_text $'/srv/project\nholder s9' "" "" s1
  [ "$status" -eq 1 ]
  [ -z "$output" ]
  run to_copy_record_text /srv/project "" "" "s1 s2"
  [ "$status" -eq 1 ]
  run to_copy_record_text /srv/project "4242" "" s1
  [ "$status" -eq 1 ]
  run to_copy_record_text /srv/project "" ""
  [ "$status" -eq 1 ]
}

@test "the record lies beside the copy and is read only whole" {
  run read_copy_record "$copy"
  [ "$status" -eq 1 ]
  record="$(copy_record_path "$copy")"
  [ "$record" = "$copy.record" ]
  to_copy_record_text /srv/project "" "" s1 >"$record"
  run read_copy_record "$copy"
  [ "$status" -eq 0 ]
  run copy_record_holders "$output"
  [ "$output" = s1 ]
  printf 'project /srv/project\nholder s1\nprogram 1\n' >"$record"
  run read_copy_record "$copy"
  [ "$status" -eq 1 ]
  [ -z "$output" ]
  rm "$record"
  mkdir "$record"
  run read_copy_record "$copy"
  [ "$status" -eq 1 ]
}
