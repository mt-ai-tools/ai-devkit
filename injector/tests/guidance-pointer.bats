bats_require_minimum_version 1.5.0

# Behavior tests for the guidance pointer: it names a folder holding entries,
# and says to read the entry that covers what is built before building it.
# When a folder is named, passed over or refused is the pointed collection's,
# proved through the conventions pointer.

setup() {
  pointer="$BATS_TEST_DIRNAME/../steps/guidance-pointer.sh"
  mkdir "$BATS_TEST_TMPDIR/guidance"
  printf '# Cards\n' >"$BATS_TEST_TMPDIR/guidance/cards.md"
}

@test "a guidance folder with entries is named" {
  run "$pointer" "$BATS_TEST_TMPDIR/guidance"
  [ "$status" -eq 0 ]
  [[ "$output" == *"Written guidance lives in: $BATS_TEST_TMPDIR/guidance"* ]]
}

@test "the pointer says to read the covering entry before building" {
  run "$pointer" "$BATS_TEST_TMPDIR/guidance"
  [ "$status" -eq 0 ]
  [[ "$output" == *"Read the entry that covers what you build before you build it."* ]]
}
