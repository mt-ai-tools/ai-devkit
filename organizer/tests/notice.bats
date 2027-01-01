# shellcheck disable=SC2154 # The throwaway project's variables are set by the setup the suite loads.
# shellcheck disable=SC1010 # done is the organizer's subcommand here, never a loop's end.
bats_require_minimum_version 1.5.0

# Behavior tests for the change notice, through the turn reminder: a session
# is told once of each change to a brief that its taken brief names, by the
# brief's name and where it changed, and of a named brief gone; never of a
# brief its brief does not name; and its kept copies go with its marks.

load project

setup() {
  setup_project
  hook="$kit/organizer/hooks/turn-hook.sh"
  end_hook="$kit/organizer/hooks/end-hook.sh"
  kept="$project/aidk-organizer/kept"
  place aidk-plans
  sectioned p2-required role-sets
  sectioned p3-conditional media-bucket
  sectioned p2-required role
  sectioned p4-optional file-trash
  # Names role-sets in its text, and media-bucket only in its after list.
  taker role-work "[media-bucket]" "It builds on role-sets as it stands."
  taker role-view "[]" "It reads role-sets too."
  since="2026-10-04T19:30:00Z"
  age="$(age_hours_words 2)"
  reminder="$(turn_held_note role-work "$age")"
}

# The folder is opened up again whatever a test did to it, so the run's
# temporary folder can always be cleared.
teardown() {
  [ ! -d "$kept" ] || chmod -R u+rwx "$kept"
}

# A brief laid out as the brief-writer's shape lays one out: a header, a
# title, a Why, numbered decisions and numbered steps.
sectioned() {
  printf -- '---\nsummary: Sectioned.\nafter: []\ntouches: [aidk-plans]\ncreates: []\n---\n\n# %s\n\n## Why\n\nThe first reason.\n\n## Decisions\n\n20. **One.** Settled one way.\n    Its reason.\n\n21. **Two.** Settled.\n\n## Steps\n\n4. **Four.** Nothing built yet.\n\n5. **Five.** Later.\n\nThe steps end here.\n' \
    "$2" >"$plans/$1/$2.md"
}

# A brief that names others: name, after list, and the line of its text.
taker() {
  printf -- '---\nsummary: Taker.\nafter: %s\ntouches: [aidk-plans]\ncreates: []\n---\n\n# %s\n\n%s\n' \
    "$2" "$1" "$3" >"$plans/p2-required/$1.md"
}

# One text in a file replaced by another; fails where the old text is not
# there, so a change that changed nothing never passes for one.
change() {
  local text
  text="$(<"$1")"
  [[ "$text" == *"$2"* ]] || return 1
  printf '%s\n' "${text/"$2"/"$3"}" >"$1"
}

# The turn reminder, run on a turn's event for a session, with the
# organizer's clock pinned.
turn() {
  run --separate-stderr bash -c "printf '%s' '{\"session_id\":\"$1\",\"prompt\":\"go on\"}' | PATH='$fakebin:$PATH' '$hook'"
}

@test "a session's first turn with a taken brief says the reminder alone" {
  mark role-work session-1 "$since"
  turn session-1
  [ "$status" -eq 0 ]
  [ "$output" = "$reminder" ]
}

@test "a session holding no brief, asked by hand, is told nothing and nothing fails" {
  run --separate-stderr "$kit/organizer/bin/organizer.sh" changed session-1
  [ "$status" -eq 0 ]
  [ -z "$output" ]
  [ -z "$stderr" ]
}

@test "a named brief changed in a decision and a step is told once, naming both and no word of its text" {
  mark role-work session-1 "$since"
  turn session-1
  change "$plans/p2-required/role-sets.md" "Settled one way." "Settled zebrawood way."
  change "$plans/p2-required/role-sets.md" "Nothing built yet." "Zebrawood built."
  turn session-1
  [ "$status" -eq 0 ]
  decision="$(notice_decision_words 20)"
  step="$(notice_step_words 4)"
  places="$(notice_places_words "$decision" "$step")"
  expected="$reminder"$'\n'"$(turn_changed_note role-sets "$places")"
  [ "$output" = "$expected" ]
  [[ "$output" != *[Zz]ebrawood* ]]
  turn session-1
  [ "$status" -eq 0 ]
  [ "$output" = "$reminder" ]
}

@test "a change under another heading, or after a numbered list, names the heading; one in the header names the header" {
  mark role-work session-1 "$since"
  turn session-1
  change "$plans/p2-required/role-sets.md" "The first reason." "The second reason."
  turn session-1
  [ "$status" -eq 0 ]
  places="$(notice_heading_words Why)"
  expected="$reminder"$'\n'"$(turn_changed_note role-sets "$places")"
  [ "$output" = "$expected" ]
  change "$plans/p2-required/role-sets.md" "The steps end here." "The steps stop here."
  turn session-1
  [ "$status" -eq 0 ]
  places="$(notice_heading_words Steps)"
  expected="$reminder"$'\n'"$(turn_changed_note role-sets "$places")"
  [ "$output" = "$expected" ]
  change "$plans/p2-required/role-sets.md" "summary: Sectioned." "summary: Resectioned."
  turn session-1
  [ "$status" -eq 0 ]
  places="$(notice_header_words)"
  expected="$reminder"$'\n'"$(turn_changed_note role-sets "$places")"
  [ "$output" = "$expected" ]
}

@test "a brief named only in the after list is told the same way" {
  mark role-work session-1 "$since"
  turn session-1
  change "$plans/p3-conditional/media-bucket.md" "Settled one way." "Settled the other way."
  turn session-1
  [ "$status" -eq 0 ]
  places="$(notice_decision_words 20)"
  expected="$reminder"$'\n'"$(turn_changed_note media-bucket "$places")"
  [ "$output" = "$expected" ]
}

@test "a named brief finished and gone is told once, as gone" {
  mark role-work session-1 "$since"
  turn session-1
  run organizer done media-bucket
  [ "$status" -eq 0 ]
  turn session-1
  [ "$status" -eq 0 ]
  expected="$reminder"$'\n'"$(turn_gone_note media-bucket)"
  [ "$output" = "$expected" ]
  turn session-1
  [ "$status" -eq 0 ]
  [ "$output" = "$reminder" ]
}

@test "a brief the taken brief does not name changes, and nothing is said" {
  mark role-work session-1 "$since"
  turn session-1
  change "$plans/p4-optional/file-trash.md" "Settled one way." "Settled the other way."
  turn session-1
  [ "$status" -eq 0 ]
  [ "$output" = "$reminder" ]
}

@test "a brief whose name only opens a longer name in the text, and is nowhere a whole word, changes, and nothing is said" {
  mark role-work session-1 "$since"
  turn session-1
  change "$plans/p2-required/role.md" "Settled one way." "Settled the other way."
  turn session-1
  [ "$status" -eq 0 ]
  [ "$output" = "$reminder" ]
}

@test "two sessions whose briefs name one brief are each told once, and neither's turn uses up the other's" {
  mark role-work session-1 "$since"
  mark role-view session-2 "$since"
  other="$(turn_held_note role-view "$age")"
  turn session-1
  turn session-2
  change "$plans/p2-required/role-sets.md" "Settled one way." "Settled the other way."
  places="$(notice_decision_words 20)"
  told="$(turn_changed_note role-sets "$places")"
  turn session-1
  [ "$output" = "$reminder"$'\n'"$told" ]
  turn session-1
  [ "$output" = "$reminder" ]
  turn session-2
  [ "$status" -eq 0 ]
  [ "$output" = "$other"$'\n'"$told" ]
}

@test "a session's kept copies go with its end, its free and its last done, and another session's stay" {
  mark role-work session-1 "$since"
  mark role-view session-2 "$since"
  turn session-1
  turn session-2
  [ -d "$kept/session-1" ]
  run --separate-stderr bash -c "printf '%s' '{\"session_id\":\"session-1\"}' | '$end_hook'"
  [ "$status" -eq 0 ]
  [ ! -e "$kept/session-1" ]
  [ -d "$kept/session-2" ]

  mark role-work session-1 "$since"
  turn session-1
  [ -d "$kept/session-1" ]
  run organizer free session-1
  [ "$status" -eq 0 ]
  [ ! -e "$kept/session-1" ]
  [ -d "$kept/session-2" ]

  # A done that leaves the session another brief keeps its copies.
  mark role-work session-1 "$since"
  mark file-trash session-1 "$since"
  turn session-1
  run organizer done file-trash
  [ "$status" -eq 0 ]
  [ -d "$kept/session-1" ]
  run organizer done role-work
  [ "$status" -eq 0 ]
  [ ! -e "$kept/session-1" ]
  [ -d "$kept/session-2" ]
}

@test "a kept copies folder that cannot be written says the organizer could not tell, and the turn goes on" {
  mark role-work session-1 "$since"
  mkdir -p "$kept"
  chmod 555 "$kept"
  turn session-1
  [ "$status" -eq 0 ]
  expected="$reminder"$'\n'"$(turn_changes_unknown_note)"
  [ "$output" = "$expected" ]
}

@test "a named brief that stands in two places says the organizer could not tell" {
  mark role-work session-1 "$since"
  cp "$plans/p2-required/role-sets.md" "$plans/p4-optional/role-sets.md"
  turn session-1
  [ "$status" -eq 0 ]
  expected="$reminder"$'\n'"$(turn_changes_unknown_note)"
  [ "$output" = "$expected" ]
}
