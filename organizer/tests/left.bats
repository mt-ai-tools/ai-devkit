# shellcheck disable=SC2154 # The throwaway project's variables are set by the setup the suite loads.
bats_require_minimum_version 1.5.0

# Behavior tests for what a session leaves behind: every standing brief and
# draft it wrote, and every one it holds taken, each once, in name order;
# refused whole wherever an answer could leave one out.

load project

setup() {
  setup_project
  place aidk-plans
  brief p2-required mine "Mine." "[]" "[aidk-plans]" "[]" session-1
  draft p4-optional my-item "My item." session-1
  brief p2-required theirs "Theirs." "[]" "[aidk-plans]" "[]" session-2
  brief p2-required unsigned "Unsigned." "[]" "[aidk-plans]" "[]"
}

@test "the briefs and drafts a session wrote are listed with where they stand, in name order" {
  run --separate-stderr organizer left session-1
  [ "$status" -eq 0 ]
  [ -z "$stderr" ]
  standing="$(left_brief_at_words p2-required)"
  expected="mine"$'\t'"$(left_steps_words "$standing" 0 0)"
  expected+=$'\n'"my-item"$'\t'"$(left_draft_at_words p4-optional)"
  [ "$output" = "$expected" ]
}

@test "a brief shows how many of its steps are built, of all it has" {
  cat >>"$plans/p2-required/mine.md" <<'EOF'

## Steps

1. Built 2026-11-28 (monoframe 1a2b3c4d5; hub: this commit).

2. **The second.** Its mark on a line of its own, after a proof: `pnpm test`
   Built 2026-11-29: monoframe 2b3c4d5e6.

2b. **Split from the second.** Built
    2026-11-30 (monoframe 3c4d5e6f7).

3. **The third.** Not built yet.

## After the steps

1. Built 2026-12-01, a numbered line in another section.
EOF
  mark mine session-1 "$now"
  run --separate-stderr organizer left session-1
  [ "$status" -eq 0 ]
  [ -z "$stderr" ]
  standing="$(left_taken_words session-1)"
  expected="mine"$'\t'"$(left_steps_words "$standing" 3 4)"
  expected+=$'\n'"my-item"$'\t'"$(left_draft_at_words p4-optional)"
  [ "$output" = "$expected" ]
}

@test "a brief with no step built shows none, whatever its parts or its words say" {
  cat >>"$plans/p2-required/mine.md" <<'EOF'

## Steps

1. **Built in pieces.** Built in pieces, in order.
   - 1a. Built 2026-11-28 (monoframe 1a2b3c4d5).
   - 1b. Its text, and on the next line its mark.
     Built 2026-11-29 (monoframe 2b3c4d5e6).

2. **Half of it.** Half built 2026-11-30 (monoframe 3c4d5e6f7).
EOF
  run --separate-stderr organizer left session-1
  [ "$status" -eq 0 ]
  standing="$(left_brief_at_words p2-required)"
  expected="mine"$'\t'"$(left_steps_words "$standing" 0 2)"
  expected+=$'\n'"my-item"$'\t'"$(left_draft_at_words p4-optional)"
  [ "$output" = "$expected" ]
}

@test "a draft shows no step count, even where its text holds steps" {
  cat >>"$plans/p4-optional/my-item.md" <<'EOF'

## Steps

1. Built 2026-11-28 (monoframe 1a2b3c4d5).
EOF
  mark my-item session-1 "$now"
  run --separate-stderr organizer left session-1
  [ "$status" -eq 0 ]
  standing="$(left_brief_at_words p2-required)"
  expected="mine"$'\t'"$(left_steps_words "$standing" 0 0)"
  expected+=$'\n'"my-item"$'\t'"$(left_taken_words session-1)"
  [ "$output" = "$expected" ]
}

@test "a taken one is listed once, as taken by its holder, whichever session that is" {
  mark mine session-1 "$now"
  mark my-item session-3 "$now"
  mark unsigned session-1 "$now"
  mark theirs session-2 "$now"
  run --separate-stderr organizer left session-1
  [ "$status" -eq 0 ]
  standing="$(left_taken_words session-1)"
  expected="mine"$'\t'"$(left_steps_words "$standing" 0 0)"
  expected+=$'\n'"my-item"$'\t'"$(left_taken_words session-3)"
  expected+=$'\n'"unsigned"$'\t'"$(left_steps_words "$standing" 0 0)"
  [ "$output" = "$expected" ]
}

@test "a taken name lying in two levels is still one line, with no step count, as whose steps it would show cannot be told" {
  brief p1-critical my-item "Twice." "[]" "[aidk-plans]" "[]" session-1
  mark my-item session-2 "$now"
  run --separate-stderr organizer left session-1
  [ "$status" -eq 0 ]
  standing="$(left_brief_at_words p2-required)"
  expected="mine"$'\t'"$(left_steps_words "$standing" 0 0)"
  expected+=$'\n'"my-item"$'\t'"$(left_taken_words session-2)"
  [ "$output" = "$expected" ]
}

@test "a session that wrote and holds nothing lists nothing" {
  run --separate-stderr organizer left session-9
  [ "$status" -eq 0 ]
  [ -z "$output" ]
  rm -rf "$marks"
  run --separate-stderr organizer left session-9
  [ "$status" -eq 0 ]
  [ -z "$output" ]
}

@test "a finished brief, its mark left behind, is not listed" {
  mark gone session-1 "$now"
  run --separate-stderr organizer left session-1
  [ "$status" -eq 0 ]
  standing="$(left_brief_at_words p2-required)"
  expected="mine"$'\t'"$(left_steps_words "$standing" 0 0)"
  expected+=$'\n'"my-item"$'\t'"$(left_draft_at_words p4-optional)"
  [ "$output" = "$expected" ]
}

@test "one lying in no level is listed as in no level" {
  printf -- '---\nsummary: Flat.\ndraft: true\nwritten-by: session-1\n---\n' >"$plans/flat.md"
  run --separate-stderr organizer left session-1
  [ "$status" -eq 0 ]
  standing="$(left_brief_at_words p2-required)"
  expected="flat"$'\t'"$(left_draft_in_no_level_words)"
  expected+=$'\n'"mine"$'\t'"$(left_steps_words "$standing" 0 0)"
  expected+=$'\n'"my-item"$'\t'"$(left_draft_at_words p4-optional)"
  [ "$output" = "$expected" ]
}

@test "a session that is no session id is refused" {
  for session in "two words" ../x ""; do
    run --separate-stderr organizer left "$session"
    [ "$status" -eq 1 ]
    [ -z "$output" ]
    expected="$(refuse_bad_session_note "$session")"
    [ "$stderr" = "$expected" ]
  done
}

@test "a mark whose holder cannot be read is refused, whoever it might be" {
  mkdir -p "$marks"
  printf 'garbage\n' >"$marks/theirs"
  run --separate-stderr organizer left session-1
  [ "$status" -eq 1 ]
  [ -z "$output" ]
  expected="$(refuse_left_mark_unreadable_note theirs)"
  [ "$stderr" = "$expected" ]
}

@test "a brief whose written-by cannot be read is refused, whoever wrote it" {
  brief p2-required unreadable "Unreadable." "[]" "[aidk-plans]" "[]" "two words"
  run --separate-stderr organizer left session-1
  [ "$status" -eq 1 ]
  [ -z "$output" ]
  expected="$(refuse_left_writer_unreadable_note unreadable)"
  [ "$stderr" = "$expected" ]
}

# regression: an unreadable brief was refused as holding a control character
@test "a brief whose file cannot be read is refused, naming it" {
  chmod 000 "$plans/p2-required/mine.md"
  run --separate-stderr organizer left session-1
  chmod u+rw "$plans/p2-required/mine.md"
  [ "$status" -eq 1 ]
  [ -z "$output" ]
  expected="$(refuse_brief_unreadable_note mine)"
  [[ "$stderr" == *"$expected" ]]
}

@test "a marks folder that cannot be read is refused with the reason" {
  mkdir -p "$marks"
  chmod 000 "$marks"
  run --separate-stderr organizer left session-1
  chmod u+rwx "$marks"
  [ "$status" -eq 1 ]
  [ -z "$output" ]
  expected="$(refuse_marks_unreadable_note "$marks")"
  [ "$stderr" = "$expected" ]
}

@test "a session missing, or one more argument, is refused with the usage" {
  for args in "" "session-1 extra"; do
    # shellcheck disable=SC2086 # Split on purpose: each case is its own count of arguments.
    run --separate-stderr organizer left $args
    [ "$status" -eq 1 ]
    expected="$(refuse_usage_note)"
    [ "$stderr" = "$expected" ]
  done
}

# shellcheck disable=SC2034 # The arrays are handed to the lines' builder by name.
@test "the lines are built from what was collected: a count shown, a draft without one, and a taken name in two places without one" {
  # shellcheck source=../lib/left.sh
  . "$lib/left.sh"
  local -a names=(mine my-item twice) standings=(at-p2 at-p4 taken) counts=("1 2" "" "3 4")
  local -A files=([mine]=1 [my-item]=1 [twice]=2) at=([twice]=2)
  run --separate-stderr derive_left_lines names standings counts files at
  [ "$status" -eq 0 ]
  expected="mine"$'\t'"$(left_steps_words at-p2 1 2)"
  expected+=$'\n'"my-item"$'\t'"at-p4"
  expected+=$'\n'"twice"$'\t'"taken"
  [ "$output" = "$expected" ]
  files[twice]=1
  run --separate-stderr derive_left_lines names standings counts files at
  expected="mine"$'\t'"$(left_steps_words at-p2 1 2)"
  expected+=$'\n'"my-item"$'\t'"at-p4"
  expected+=$'\n'"twice"$'\t'"$(left_steps_words taken 3 4)"
  [ "$output" = "$expected" ]
}
