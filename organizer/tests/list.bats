# shellcheck disable=SC2154 # The throwaway project's variables are set by the setup the suite loads.
bats_require_minimum_version 1.5.0

# Behavior tests for the list: ready, waiting and taken briefs each in their
# section, in level order and then name order, each line saying its level;
# drafts counted per level and never offered, a taken one shown as taken
# instead; ages from the mark's since, a
# ready brief in a taken brief's place marked, and a broken brief shown among
# the problems and nowhere else.

load project

setup() {
  setup_project
  place monoframe/mf-users/src
  place monoframe/mf-users-old
  place monoframe/mf-media
  place aidk-plans
}

@test "a brief with nothing to wait on is ready, with its summary" {
  brief p2-required file-trash "Deleted files wait before they go." "[]" "[monoframe/mf-media]" "[]"
  run organizer list
  [ "$status" -eq 0 ]
  expected="$(list_ready_heading)"
  expected+=$'\n'"$(list_ready_line file-trash p2-required "Deleted files wait before they go.")"
  [ "$output" = "$expected" ]
}

@test "a brief with an after list waits, saying on what" {
  brief p2-required one-reporter "One reporter." "[]" "[monoframe/mf-media]" "[]"
  brief p2-required mount-parts "Mount parts." "[]" "[aidk-plans]" "[]"
  brief p2-required users-going "Users going." "[one-reporter, mount-parts]" "[monoframe/mf-users]" "[]"
  run organizer list
  [ "$status" -eq 0 ]
  expected="$(list_waiting_heading)"
  expected+=$'\n'"$(list_waiting_line users-going p2-required "one-reporter, mount-parts")"
  [[ "$output" == *"$expected"* ]]
  unwanted="$(list_ready_line users-going p2-required "Users going.")"
  [[ "$output" != *"$unwanted"* ]]
}

@test "sections come in order, parted by a blank line" {
  brief p2-required zeta "Zeta." "[]" "[aidk-plans]" "[]"
  brief p2-required alpha "Alpha." "[]" "[monoframe/mf-media]" "[]"
  brief p2-required waits "Waits." "[alpha]" "[aidk-plans]" "[]"
  brief p2-required held "Held." "[]" "[monoframe/mf-users-old]" "[]"
  mark held 0123456789abcdef "2026-10-04T21:15:00Z"
  run organizer list
  [ "$status" -eq 0 ]
  expected="$(list_ready_heading)"
  expected+=$'\n'"$(list_ready_line alpha p2-required "Alpha.")"
  expected+=$'\n'"$(list_ready_line zeta p2-required "Zeta.")"
  expected+=$'\n\n'"$(list_waiting_heading)"
  expected+=$'\n'"$(list_waiting_line waits p2-required alpha)"
  expected+=$'\n\n'"$(list_taken_heading)"
  expected+=$'\n'"$(list_taken_line held p2-required "15 min" 01234567)"
  [ "$output" = "$expected" ]
}

@test "a taken brief shows its age from the mark: minutes, hours, days" {
  brief p2-required fresh "Fresh." "[]" "[monoframe/mf-media]" "[]"
  brief p2-required hours "Hours." "[]" "[aidk-plans]" "[]"
  brief p2-required stale "Stale." "[]" "[monoframe/mf-users-old]" "[]"
  mark fresh session-fresh-1 "2026-10-04T21:29:30Z"
  mark hours session-hours-1 "2026-10-03T16:30:00Z"
  mark stale session-stale-1 "2026-10-01T09:00:00Z"
  run organizer list
  [ "$status" -eq 0 ]
  expected="$(list_taken_line fresh p2-required "0 min" session-)"
  [[ "$output" == *"$expected"* ]]
  expected="$(list_taken_line hours p2-required "29 h" session-)"
  [[ "$output" == *"$expected"* ]]
  expected="$(list_taken_line stale p2-required "3 d" session-)"
  [[ "$output" == *"$expected"* ]]
  unwanted="$(list_ready_heading)"
  [[ "$output" != *"$unwanted"* ]]
}

@test "a taken brief is neither ready nor waiting" {
  brief p2-required first "First." "[]" "[aidk-plans]" "[]"
  brief p2-required second "Second." "[first]" "[monoframe/mf-media]" "[]"
  mark first s1 "$now"
  mark second s2 "$now"
  run organizer list
  [ "$status" -eq 0 ]
  unwanted="$(list_ready_heading)"
  [[ "$output" != *"$unwanted"* ]]
  unwanted="$(list_waiting_heading)"
  [[ "$output" != *"$unwanted"* ]]
  expected="$(list_taken_line second p2-required "0 min" s2)"
  [[ "$output" == *"$expected"* ]]
}

@test "ready briefs in the same place are both listed, and neither is marked" {
  brief p2-required file-trash "Trash." "[]" "[monoframe/mf-users]" "[]"
  brief p2-required frozen-account "Frozen." "[]" "[monoframe/mf-users/src]" "[]"
  run organizer list
  [ "$status" -eq 0 ]
  expected="$(list_ready_heading)"
  expected+=$'\n'"$(list_ready_line file-trash p2-required "Trash.")"
  expected+=$'\n'"$(list_ready_line frozen-account p2-required "Frozen.")"
  [ "$output" = "$expected" ]
}

@test "a ready brief in a taken brief's place is marked with the mark's age" {
  brief p2-required file-trash "Trash." "[]" "[monoframe/mf-users/src]" "[]"
  brief p2-required frozen-account "Frozen." "[]" "[monoframe/mf-users]" "[]"
  mark frozen-account abc "2026-10-04T19:30:00Z"
  run organizer list
  [ "$status" -eq 0 ]
  expected="$(list_ready_line file-trash p2-required "Trash.")"
  expected+=$'\n'"$(list_same_place_taken_line frozen-account "2 h")"
  [[ "$output" == *"$expected"* ]]
}

@test "one brief's touches and another's creates are the same place" {
  brief p2-required makes "Makes." "[]" "[]" "[monoframe/mf-media/thumbs]"
  brief p2-required edits "Edits." "[]" "[monoframe/mf-media]" "[]"
  mark makes abc "2026-10-04T19:30:00Z"
  run organizer list
  [ "$status" -eq 0 ]
  expected="$(list_ready_line edits p2-required "Edits.")"
  expected+=$'\n'"$(list_same_place_taken_line makes "2 h")"
  [[ "$output" == *"$expected"* ]]
}

@test "a sibling sharing a prefix is not the same place" {
  brief p2-required users "Users." "[]" "[monoframe/mf-users]" "[]"
  brief p2-required users-old "Old." "[]" "[monoframe/mf-users-old]" "[]"
  mark users-old abc "2026-10-04T19:30:00Z"
  run organizer list
  [ "$status" -eq 0 ]
  [[ "$output" != *"same place"* ]]
}

@test "a broken brief is among the problems only, and the rest still lists" {
  brief p2-required good "Good." "[]" "[aidk-plans]" "[]"
  brief p2-required broken "Broken." "[nowhere]" "[aidk-plans]" "[]"
  brief p2-required broken-ready "Broken ready." "[]" "[no-such-folder]" "[]"
  run organizer list
  [ "$status" -eq 1 ]
  problem="$(problem_after_missing_note broken nowhere)"
  expected="$(list_problems_heading)"
  expected+=$'\n'"$(list_problem_line "$problem")"
  [[ "$output" == "$expected"* ]]
  problem="$(problem_touches_missing_note broken-ready no-such-folder)"
  expected="$(list_problem_line "$problem")"
  [[ "$output" == *"$expected"* ]]
  expected="$(list_ready_line good p2-required "Good.")"
  [[ "$output" == *"$expected"* ]]
  unwanted="$(list_ready_line broken-ready p2-required "Broken ready.")"
  [[ "$output" != *"$unwanted"* ]]
  unwanted="$(list_waiting_line broken p2-required nowhere)"
  [[ "$output" != *"$unwanted"* ]]
}

@test "a brief whose mark cannot be read is never ready" {
  brief p2-required held "Held." "[]" "[aidk-plans]" "[]"
  mkdir -p "$marks"
  printf 'garbage\n' >"$marks/held"
  run organizer list
  [ "$status" -eq 1 ]
  expected="$(problem_mark_unreadable_note held)"
  [[ "$output" == *"$expected"* ]]
  unwanted="$(list_ready_line held p2-required "Held.")"
  [[ "$output" != *"$unwanted"* ]]
}

@test "an empty briefs folder lists nothing, and a missing one is refused" {
  run organizer list
  [ "$status" -eq 0 ]
  [ -z "$output" ]
  rm -r "$plans"
  run --separate-stderr organizer list
  [ "$status" -eq 1 ]
  expected="$(refuse_no_briefs_folder_note "$plans")"
  [ "$stderr" = "$expected" ]
}

@test "a briefs folder set in the config file is the one listed" {
  mkdir -p "$project/docs/plans/p4-optional"
  printf 'AIDK_PLANS=docs/plans\n' >"$project/aidk-config.env"
  printf -- '---\nsummary: Moved.\nafter: []\ntouches: [docs]\ncreates: []\n---\n' >"$project/docs/plans/p4-optional/moved.md"
  run organizer list
  [ "$status" -eq 0 ]
  expected="$(list_ready_heading)"
  expected+=$'\n'"$(list_ready_line moved p4-optional "Moved.")"
  [ "$output" = "$expected" ]
}

@test "a config file the kit refuses stops the list with the config's reason" {
  . "$BATS_TEST_DIRNAME/../../lib/readers/config.sh"
  printf 'AIDK_ORGANIZER=no-such-folder\n' >"$project/aidk-config.env"
  run --separate-stderr organizer list
  [ "$status" -eq 1 ]
  [ -z "$output" ]
  expected="$(config_path_missing_note 1 AIDK_ORGANIZER "$project/no-such-folder")"
  [ "$stderr" = "$expected" ]
}

@test "an unknown subcommand or a wrong count of words is refused with the usage" {
  run --separate-stderr organizer lsit
  [ "$status" -eq 1 ]
  expected="$(refuse_usage_note)"
  [ "$stderr" = "$expected" ]
  run --separate-stderr organizer list extra
  [ "$status" -eq 1 ]
  expected="$(refuse_usage_note)"
  [ "$stderr" = "$expected" ]
  run --separate-stderr organizer
  [ "$status" -eq 1 ]
  expected="$(refuse_usage_note)"
  [ "$stderr" = "$expected" ]
}

@test "briefs from every level are listed; a draft is never offered, and a brief in no level is a problem only" {
  brief p1-critical urgent "Urgent." "[]" "[aidk-plans]" "[]"
  brief p4-optional later "Later." "[urgent]" "[aidk-plans]" "[]"
  draft p3-conditional item "Item."
  printf -- '---\nsummary: Flat.\nafter: []\ntouches: [aidk-plans]\ncreates: []\n---\n' >"$plans/flat.md"
  run organizer list
  [ "$status" -eq 1 ]
  expected="$(list_problems_heading)"
  problem="$(problem_in_no_level_note flat)"
  expected+=$'\n'"$(list_problem_line "$problem")"
  expected+=$'\n\n'"$(list_ready_heading)"
  expected+=$'\n'"$(list_ready_line urgent p1-critical "Urgent.")"
  expected+=$'\n\n'"$(list_waiting_heading)"
  expected+=$'\n'"$(list_waiting_line later p4-optional urgent)"
  expected+=$'\n\n'"$(list_unwritten_heading)"
  expected+=$'\n'"$(list_unwritten_count_line p1-critical 0)"
  expected+=$'\n'"$(list_unwritten_count_line p2-required 0)"
  expected+=$'\n'"$(list_unwritten_named_line p3-conditional 1 item)"
  expected+=$'\n'"$(list_unwritten_count_line p4-optional 0)"
  expected+=$'\n'"$(list_unwritten_count_line p5-delayed 0)"
  [ "$output" = "$expected" ]
}

# The line's form is what a session searches the list by, and what the
# operator reads the order off, so it is spelled here rather than read from
# the words.
@test "a line names the brief, then its level in brackets, then what it says" {
  brief p1-critical billing-tiers "Plans and tiers." "[]" "[aidk-plans]" "[]"
  run organizer list
  [ "$status" -eq 0 ]
  [ "${lines[1]}" = "- billing-tiers [p1-critical] — Plans and tiers." ]
}

@test "every section is in level order, then name order, and every line says its level" {
  brief p3-conditional alpha "Alpha." "[]" "[aidk-plans]" "[]"
  brief p1-critical zeta "Zeta." "[]" "[aidk-plans]" "[]"
  brief p1-critical beta "Beta." "[]" "[aidk-plans]" "[]"
  brief p4-optional aaa-waits "Waits." "[zeta]" "[aidk-plans]" "[]"
  brief p2-required zz-waits "Waits too." "[alpha]" "[aidk-plans]" "[]"
  brief p4-optional a-held "Held." "[]" "[monoframe/mf-media]" "[]"
  brief p2-required z-held "Held too." "[]" "[monoframe/mf-users-old]" "[]"
  mark a-held s1 "$now"
  mark z-held s2 "$now"
  run organizer list
  [ "$status" -eq 0 ]
  expected="$(list_ready_heading)"
  expected+=$'\n'"$(list_ready_line beta p1-critical "Beta.")"
  expected+=$'\n'"$(list_ready_line zeta p1-critical "Zeta.")"
  expected+=$'\n'"$(list_ready_line alpha p3-conditional "Alpha.")"
  expected+=$'\n\n'"$(list_waiting_heading)"
  expected+=$'\n'"$(list_waiting_line zz-waits p2-required alpha)"
  expected+=$'\n'"$(list_waiting_line aaa-waits p4-optional zeta)"
  expected+=$'\n\n'"$(list_taken_heading)"
  expected+=$'\n'"$(list_taken_line z-held p2-required "0 min" s2)"
  expected+=$'\n'"$(list_taken_line a-held p4-optional "0 min" s1)"
  [ "$output" = "$expected" ]
}

@test "a taken draft is shown among the taken and left out of the count; an untaken one stays counted" {
  draft p3-conditional held-item "Held."
  draft p3-conditional free-item "Free."
  mark held-item s1 "$now"
  run organizer list
  [ "$status" -eq 0 ]
  expected="$(list_taken_heading)"
  expected+=$'\n'"$(list_taken_line held-item p3-conditional "0 min" s1)"
  expected+=$'\n\n'"$(list_unwritten_heading)"
  expected+=$'\n'"$(list_unwritten_count_line p1-critical 0)"
  expected+=$'\n'"$(list_unwritten_count_line p2-required 0)"
  expected+=$'\n'"$(list_unwritten_named_line p3-conditional 1 free-item)"
  expected+=$'\n'"$(list_unwritten_count_line p4-optional 0)"
  expected+=$'\n'"$(list_unwritten_count_line p5-delayed 0)"
  [ "$output" = "$expected" ]
}

@test "drafts are counted per draft level, the first one's named, and never offered" {
  brief p2-required ready-one "Ready." "[]" "[aidk-plans]" "[]"
  draft p3-conditional zz-on-trigger "On trigger."
  draft p3-conditional aa-when-asked "When asked."
  draft p4-optional someday "Someday."
  draft p4-optional also-someday "Also someday."
  draft p4-optional third-someday "Third."
  run organizer list
  [ "$status" -eq 0 ]
  expected="$(list_ready_heading)"
  expected+=$'\n'"$(list_ready_line ready-one p2-required "Ready.")"
  expected+=$'\n\n'"$(list_unwritten_heading)"
  expected+=$'\n'"$(list_unwritten_count_line p1-critical 0)"
  expected+=$'\n'"$(list_unwritten_count_line p2-required 0)"
  expected+=$'\n'"$(list_unwritten_named_line p3-conditional 2 "aa-when-asked, zz-on-trigger")"
  expected+=$'\n'"$(list_unwritten_count_line p4-optional 3)"
  expected+=$'\n'"$(list_unwritten_count_line p5-delayed 0)"
  [ "$output" = "$expected" ]
}

@test "the most urgent level holding drafts is named, every other is a count alone, and a broken draft is not counted" {
  draft p4-optional when-asked "When asked."
  printf -- '---\ndraft: true\n---\n' >"$plans/p3-conditional/no-summary.md"
  run organizer list
  [ "$status" -eq 1 ]
  expected="$(list_problems_heading)"
  problem="$(problem_missing_field_note no-summary summary)"
  expected+=$'\n'"$(list_problem_line "$problem")"
  expected+=$'\n\n'"$(list_unwritten_heading)"
  expected+=$'\n'"$(list_unwritten_count_line p1-critical 0)"
  expected+=$'\n'"$(list_unwritten_count_line p2-required 0)"
  expected+=$'\n'"$(list_unwritten_count_line p3-conditional 0)"
  expected+=$'\n'"$(list_unwritten_named_line p4-optional 1 when-asked)"
  expected+=$'\n'"$(list_unwritten_count_line p5-delayed 0)"
  [ "$output" = "$expected" ]
}

@test "drafts are counted in every level, and those of the most urgent one holding any are named" {
  draft p1-critical urgent-item "Urgent."
  draft p2-required soon-item "Soon."
  draft p4-optional someday "Someday."
  run organizer list
  [ "$status" -eq 0 ]
  expected="$(list_unwritten_heading)"
  expected+=$'\n'"$(list_unwritten_named_line p1-critical 1 urgent-item)"
  expected+=$'\n'"$(list_unwritten_count_line p2-required 1)"
  expected+=$'\n'"$(list_unwritten_count_line p3-conditional 0)"
  expected+=$'\n'"$(list_unwritten_count_line p4-optional 1)"
  expected+=$'\n'"$(list_unwritten_count_line p5-delayed 0)"
  [ "$output" = "$expected" ]
}

# regression: problem brief names read through a pipe whose failure went unseen.
@test "the problems' brief names that cannot be read refuse the list and the drafts, showing nothing" {
  brief p2-required ready-one "Ready." "[]" "[aidk-plans]" "[]"
  draft p3-conditional good-draft "Good."
  draft p3-conditional bad-draft ">"
  # A cut that fails where it takes the brief off a problem row.
  real_cut="$(command -v cut)"
  cat >"$fakebin/cut" <<EOF
#!/usr/bin/env bash
case " \$* " in *" -f 1 "*) exit 2 ;; esac
exec $real_cut "\$@"
EOF
  chmod +x "$fakebin/cut"
  run --separate-stderr organizer list
  [ "$status" -eq 1 ]
  [ -z "$output" ]
  expected="$(refuse_list_unfinished_note)"
  [ "$stderr" = "$expected" ]
  run --separate-stderr organizer drafts
  [ "$status" -eq 1 ]
  [ -z "$output" ]
  expected="$(refuse_drafts_unfinished_note)"
  [ "$stderr" = "$expected" ]
}

# regression: level order read from a substitution whose failure went unseen.
@test "rows that cannot be put in level order refuse the list and the drafts, showing nothing" {
  brief p2-required ready-one "Ready." "[]" "[aidk-plans]" "[]"
  draft p3-conditional good-draft "Good."
  # A sort that fails where it orders rows by level, as only the level order does.
  real_sort="$(command -v sort)"
  cat >"$fakebin/sort" <<EOF
#!/usr/bin/env bash
case " \$* " in *" -k1,1n "*) exit 2 ;; esac
exec $real_sort "\$@"
EOF
  chmod +x "$fakebin/sort"
  run --separate-stderr organizer list
  [ "$status" -eq 1 ]
  [ -z "$output" ]
  expected="$(refuse_list_unfinished_note)"
  [ "$stderr" = "$expected" ]
  run --separate-stderr organizer drafts
  [ "$status" -eq 1 ]
  [ -z "$output" ]
  expected="$(refuse_drafts_unfinished_note)"
  [ "$stderr" = "$expected" ]
}
