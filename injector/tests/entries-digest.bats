bats_require_minimum_version 1.5.0

# Behavior tests for the digest: tagged summaries appear from both the rules
# and the shapes, untagged ones don't, and a file with broken frontmatter is
# named instead of silently dropped.

setup() {
  digest="$BATS_TEST_DIRNAME/../steps/entries-digest.sh"
  . "$BATS_TEST_DIRNAME/../lib/refusal.sh"
  rules="$BATS_TEST_TMPDIR/rules"
  mkdir "$rules"
  printf -- '---\nenforce: [premise]\nsummary: Premise summary.\n---\n# P\n' >"$rules/premise-rule.md"
  printf -- '---\nenforce: [before-thinking]\nsummary: Thinking summary.\n---\n# T\n' >"$rules/thinking-rule.md"
  printf -- '---\nenforce: [before-finishing]\nsummary: Finishing summary.\n---\n# F\n' >"$rules/finishing-rule.md"
  printf -- '---\nenforce: [before-thinking]\n---\n# Broken: no summary\n' >"$rules/no-summary.md"
  printf -- '# Broken: no frontmatter at all\n' >"$rules/no-frontmatter.md"
  printf 'not a rule\n' >"$rules/README.md"
  shapes="$BATS_TEST_TMPDIR/shapes"
  mkdir "$shapes"
  printf -- '---\nenforce: [before-thinking]\nsummary: Shape summary.\n---\n# S\n' >"$shapes/a-shape.md"
}

# The folder is opened up again whatever a test did, so the run's temporary
# folder can always be cleared.
teardown() {
  chmod u+rwx "$rules"
}

@test "premise and before-thinking rules appear with their summaries" {
  run "$digest" "$rules" "$shapes"
  [ "$status" -eq 0 ]
  [[ "$output" == *"premise-rule — Premise summary."* ]]
  [[ "$output" == *"thinking-rule — Thinking summary."* ]]
}

@test "before-finishing rules and the README stay out of the digest" {
  run "$digest" "$rules" "$shapes"
  [[ "$output" != *"Finishing summary."* ]]
  [[ "$output" != *"not a rule"* ]]
}

@test "a rule missing frontmatter is named rather than dropped" {
  run "$digest" "$rules" "$shapes"
  [[ "$output" == *"no-summary — no summary:"* ]]
  [[ "$output" == *"no-frontmatter — no enforce: and summary:"* ]]
}

@test "a missing rules directory refuses the turn and says where it looked" {
  run --separate-stderr "$digest" "$BATS_TEST_TMPDIR/nowhere" "$shapes"
  [ "$status" -eq 2 ]
  [ -z "$output" ]
  note="$(no_rules_note "$BATS_TEST_TMPDIR/nowhere")"
  [[ "$stderr" == *"$note"* ]]
}

@test "a rules directory that cannot be listed refuses the turn with that reason, not as one with no rules" {
  . "$BATS_TEST_DIRNAME/../../lib/readers/collection.sh"
  chmod 000 "$rules"
  run --separate-stderr "$digest" "$rules" "$shapes"
  [ "$status" -eq 2 ]
  [ -z "$output" ]
  note="$(collection_unreadable_note "$rules")"
  [ "$stderr" = "$note" ]
}

@test "a shape's line is drawn from the shapes folder, in name order among the rules, and the pointer names that folder" {
  run "$digest" "$rules" "$shapes"
  [ "$status" -eq 0 ]
  [[ "$output" == *"Full text: $rules and $shapes"* ]]
  [[ "$output" == *"- a-shape — Shape summary."$'\n'"- thinking-rule — Thinking summary."* ]]
}

@test "a missing shapes directory refuses the turn and says where it looked" {
  run --separate-stderr "$digest" "$rules" "$BATS_TEST_TMPDIR/nowhere"
  [ "$status" -eq 2 ]
  [ -z "$output" ]
  note="$(no_shapes_note "$BATS_TEST_TMPDIR/nowhere")"
  [[ "$stderr" == *"$note"* ]]
}

# regression: a rule file that could not be read was listed as one missing its frontmatter, and the turn ran without it.
@test "a rule file that cannot be read refuses the turn" {
  chmod 000 "$rules/premise-rule.md"
  run --separate-stderr "$digest" "$rules" "$shapes"
  [ "$status" -eq 2 ]
  [ -z "$output" ]
}
