bats_require_minimum_version 1.5.0

# Behavior tests for the pool: one folder for each kind of copy, a missing pool
# made one level only, and a pool or kind that could reach elsewhere refused.

setup() {
  part="$BATS_TEST_DIRNAME/.."
  . "$part/lib/hold-text.sh"
  . "$part/lib/pool.sh"
  top="$(cd "$BATS_TEST_TMPDIR" && pwd -P)"
  pool="$top/pool"
}

@test "a missing pool is made at first use, with the kind's folder in it" {
  run make_copies_folder "$pool" sessions
  [ "$status" -eq 0 ]
  [ "$output" = "$pool/sessions" ]
  [ -d "$pool/sessions" ]
}

@test "each kind of copy has its own folder of a pool that stands" {
  mkdir "$pool"
  touch "$pool/kept"
  run make_copies_folder "$pool" clean
  [ "$output" = "$pool/clean" ]
  run make_copies_folder "$pool" sessions
  [ "$output" = "$pool/sessions" ]
  run make_copies_folder "$pool" clean
  [ "$status" -eq 0 ]
  [ "$output" = "$pool/clean" ]
  [ -e "$pool/kept" ]
}

@test "the folder is handed back with no link in it" {
  mkdir "$top/real"
  ln -s "$top/real" "$top/linked"
  run make_copies_folder "$top/linked/" clean
  [ "$status" -eq 0 ]
  [ "$output" = "$top/real/clean" ]
}

@test "a pool whose parent is missing is refused, and no folder made" {
  run make_copies_folder "$top/missing/pool" clean
  [ "$status" -eq 1 ]
  [ -z "$output" ]
  [ ! -e "$top/missing" ]
}

@test "a relative pool or a kind that could reach elsewhere is refused" {
  cd "$top"
  run make_copies_folder pool clean
  [ "$status" -eq 1 ]
  [ ! -e pool ]
  for kind in ../clean .hidden a/b "" -x; do
    run make_copies_folder "$pool" "$kind"
    [ "$status" -eq 1 ]
    [ -z "$output" ]
  done
  [ ! -e "$pool" ]
}
