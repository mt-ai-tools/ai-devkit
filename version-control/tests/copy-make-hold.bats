bats_require_minimum_version 1.5.0

# Behavior tests for reading a copy-make hold: the standing hold's text on a
# copy's name, read back as its make printed it, and nothing for a name that
# is free. Two names are held in one folder, so a reader that read another
# name's hold would show.

setup() {
  part="$BATS_TEST_DIRNAME/.."
  . "$part/lib/hold-text.sh"
  . "$part/../lib/runners/lock.sh"
  . "$part/lib/holds.sh"
  . "$part/lib/asking-program.sh"
  . "$part/lib/copy-make-hold.sh"
  folder="$BATS_TEST_TMPDIR/kind"
  mkdir -p "$folder"
}

@test "the reader prints the text the hold's make printed, for each of two names held in one folder" {
  first="$(hold_copy_make "$folder" one "$$")"
  second="$(hold_copy_make "$folder" two "$$")"
  run --separate-stderr read_copy_make_hold "$folder" one
  [ "$status" -eq 0 ]
  [ "$output" = "$first" ]
  run --separate-stderr read_copy_make_hold "$folder" two
  [ "$status" -eq 0 ]
  [ "$output" = "$second" ]
}

@test "the reader gives status 1, printing nothing, for a free name" {
  hold_copy_make "$folder" one "$$" >/dev/null
  hold_copy_make "$folder" two "$$" >/dev/null
  run --separate-stderr read_copy_make_hold "$folder" three
  [ "$status" -eq 1 ]
  [ -z "$output" ]
  [ -z "$stderr" ]
}
