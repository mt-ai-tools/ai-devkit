bats_require_minimum_version 1.5.0

# Behavior test for the part's boundary: version control knows nothing of how
# sessions share or split their work, so no file of it sources or names the
# kit's part for that. This file names it to look for it, and is left out.

@test "no file of version control sources or names the part for working apart" {
  part="$BATS_TEST_DIRNAME/.."
  run grep -rli --exclude="$(basename "$BATS_TEST_FILENAME")" workplace "$part"
  [ "$status" -eq 1 ]
  [ -z "$output" ]
}
