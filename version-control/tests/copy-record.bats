bats_require_minimum_version 1.5.0

# Behavior tests for the writing of a copy's record: a record written whole
# and read back with each of its lines, a further holder's name and a new
# program written into it with the rest kept, a make with no Claude Code
# program above it recording none, and a name that is no hold name refused
# with nothing written.

setup() {
  part="$BATS_TEST_DIRNAME/.."
  . "$part/../lib/readers/copy-record.sh"
  . "$part/lib/hold-text.sh"
  . "$part/lib/asking-program.sh"
  . "$part/lib/copy-record.sh"
  top="$(cd "$BATS_TEST_TMPDIR" && pwd -P)"
  mkdir -p "$top/copies"
  copy="$top/copies/s1"
  project="$top/project"
  changed=$'0123abcd notes.txt\ngone mods/one/a file.txt'
}

# The record as the reader reads it back, one line for each value, as
# "<what> <value>".
record_read_back() {
  local text project holders program changed
  local -a holder_list=() changed_list=()
  text="$(read_copy_record "$copy")" || return 1
  project="$(copy_record_project "$text")"
  holders="$(copy_record_holders "$text")"
  program="$(copy_record_program "$text")"
  changed="$(copy_record_changed "$text")"
  printf 'project %s\n' "$project"
  mapfile -t holder_list <<<"$holders"
  printf 'holder %s\n' "${holder_list[@]}"
  [ -z "$program" ] || printf 'program %s\n' "$program"
  [ -n "$changed" ] || return 0
  mapfile -t changed_list <<<"$changed"
  printf 'changed %s\n' "${changed_list[@]}"
}

@test "a record is written whole and read back with each of its lines" {
  run write_copy_record "$copy" "$project" "4242 987654" "$changed" s1
  [ "$status" -eq 0 ]
  run record_read_back
  [ "$status" -eq 0 ]
  [ "$output" = "project $project
holder s1
program 4242 987654
changed 0123abcd notes.txt
changed gone mods/one/a file.txt" ]
  leftovers=("$top/copies/s1.record".*)
  [ ! -e "${leftovers[0]}" ]
}

@test "a further holder's name is added after the names held, the rest kept" {
  write_copy_record "$copy" "$project" "4242 987654" "$changed" s1
  run add_copy_record_holder "$copy" s2
  [ "$status" -eq 0 ]
  run add_copy_record_holder "$copy" s1
  [ "$status" -eq 0 ]
  run record_read_back
  [ "$output" = "project $project
holder s1
holder s2
program 4242 987654
changed 0123abcd notes.txt
changed gone mods/one/a file.txt" ]
}

@test "a new program is written in place of the one named, the rest kept" {
  write_copy_record "$copy" "$project" "" "$changed" s1 s2
  run set_copy_record_program "$copy" "5151 13"
  [ "$status" -eq 0 ]
  run set_copy_record_program "$copy" "6262 14"
  [ "$status" -eq 0 ]
  run set_copy_record_program "$copy" ""
  [ "$status" -eq 1 ]
  run record_read_back
  [ "$output" = "project $project
holder s1
holder s2
program 6262 14
changed 0123abcd notes.txt
changed gone mods/one/a file.txt" ]
}

@test "a make with no Claude Code program above it records none" {
  (sleep 60 >/dev/null 2>&1 & echo $! >"$top/orphan")
  orphan="$(<"$top/orphan")"
  program="$(find_asking_program "$orphan")"
  kill "$orphan"
  run write_copy_record "$copy" "$project" "$program" "" s1
  [ "$status" -eq 0 ]
  run record_read_back
  [ "$output" = "project $project
holder s1" ]
}

@test "a name that is no hold name is refused, and nothing written" {
  for holder in ../s1 .s1 "s 1" ""; do
    run write_copy_record "$copy" "$project" "" "" "$holder"
    [ "$status" -eq 1 ]
    [ ! -e "$copy.record" ]
  done
  run write_copy_record "$copy" "$project" "" ""
  [ "$status" -eq 1 ]
  write_copy_record "$copy" "$project" "" "" s1
  run add_copy_record_holder "$copy" ../s2
  [ "$status" -eq 1 ]
  run record_read_back
  [ "$output" = "project $project
holder s1" ]
}

@test "a record that cannot be read is not written again" {
  printf 'holder s1\n' >"$copy.record"
  run add_copy_record_holder "$copy" s2
  [ "$status" -eq 1 ]
  run set_copy_record_program "$copy" "5151 13"
  [ "$status" -eq 1 ]
  [ "$(<"$copy.record")" = "holder s1" ]
}
