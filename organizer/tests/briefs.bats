bats_require_minimum_version 1.5.0

# Behavior tests for the briefs' rows and finding a brief by name: a row for
# every file in every level and every file in none, each carrying its level,
# its draft mark and its writer; a name found in exactly one level, never in none or in
# two.

load project

setup() {
  setup_project
  . "$lib/briefs.sh"
  us="$HEADER_US"
}

@test "every row carries its level, its draft mark and its writer, in name order" {
  brief p3-conditional when-ready "When." "[]" "[aidk-plans]" "[]"
  draft p3-conditional an-item "Item." session-1
  printf -- '---\nsummary: Flat.\n---\n' >"$plans/flat.md"
  printf '# About the briefs\n' >"$plans/p2-required/README.md"
  run list_brief_rows "$plans"
  [ "$status" -eq 0 ]
  expected="an-item${us}Item.${us}${us}${us}${us}true${us}session-1${us}p3-conditional
flat${us}Flat.${us}${us}${us}${us}${us}${us}
when-ready${us}When.${us}[]${us}[aidk-plans]${us}[]${us}${us}${us}p3-conditional"
  [ "$output" = "$expected" ]
}

@test "a row is read by field name, and one whose fields do not count is refused, never read shifted" {
  local -A fields
  parse_brief_row "an-item${us}Item.${us}${us}${us}${us}true${us}session-1${us}" fields
  [ "${fields[name]}" = an-item ]
  [ "${fields[$DRAFT_FIELD]}" = true ]
  [ "${fields[$WRITER_FIELD]}" = session-1 ]
  [ -z "${fields[level]}" ]
  run parse_brief_row "an-item${us}Item.${us}x${us}${us}${us}${us}true${us}session-1${us}p3-conditional" fields
  [ "$status" -eq 1 ]
}

@test "a level folder that cannot be listed is refused, never read as holding none" {
  brief p2-required file-trash "Trash." "[]" "[aidk-plans]" "[]"
  chmod 000 "$plans/p2-required"
  run --separate-stderr list_brief_rows "$plans"
  chmod u+rwx "$plans/p2-required"
  [ "$status" -eq 1 ]
  [ -z "$output" ]
  [ "$stderr" = "$(collection_unreadable_note "$plans/p2-required")" ]
}

@test "a name is found in the one level holding it" {
  brief p4-optional someday "Someday." "[]" "[aidk-plans]" "[]"
  run find_brief_file "$plans" someday
  [ "$output" = "$plans/p4-optional/someday.md" ]
}

@test "a name in no level, or in two, is found nowhere" {
  printf -- '---\nsummary: Flat.\n---\n' >"$plans/flat.md"
  brief p1-critical twice "Once." "[]" "[aidk-plans]" "[]"
  draft p3-conditional twice "Twice."
  run find_brief_file "$plans" flat
  [ "$status" -eq 0 ]
  [ -z "$output" ]
  run find_brief_file "$plans" twice
  [ "$status" -eq 0 ]
  [ -z "$output" ]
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
