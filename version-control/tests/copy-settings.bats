# shellcheck disable=SC2034 # make_copy hands the arrays of paths left out and patterns kept on by their names.
bats_require_minimum_version 1.5.0

# Behavior test for the settings a kit reads in a copy that this part's make
# made: the copy holds no config file, and the kit, mounted as a
# sub-repository and so cloned with a .git folder of its own, reads the config
# file of the project that the record beside the copy names.

setup() {
  # Git reads no config but the suite's own: a home of its own for the
  # inherited global level, and no system level.
  export HOME="$BATS_TEST_TMPDIR/home"
  export GIT_CONFIG_NOSYSTEM=1
  export GIT_AUTHOR_NAME=suite GIT_AUTHOR_EMAIL=suite@example.invalid
  export GIT_COMMITTER_NAME=suite GIT_COMMITTER_EMAIL=suite@example.invalid
  top="$(cd "$BATS_TEST_TMPDIR" && pwd -P)"
  mkdir -p "$HOME" "$top/copies" "$top/elsewhere"
  part="$BATS_TEST_DIRNAME/.."
  . "$part/lib/words.sh"
  . "$part/../lib/readers/git-variables.sh"
  . "$part/../lib/readers/copy-record.sh"
  . "$part/lib/hold-text.sh"
  . "$part/lib/copy-record.sh"
  . "$part/lib/origin.sh"
  . "$part/lib/repository.sh"
  . "$part/lib/committed-modules.sh"
  . "$part/lib/copy-steps.sh"
  . "$part/lib/copy-pushes.sh"
  . "$part/lib/copy-fetches.sh"
  . "$part/lib/copy-left-out.sh"
  . "$part/lib/copy-repository.sh"
  . "$part/lib/copy-sub-repositories.sh"
  . "$part/lib/copy.sh"

  project="$top/project"
  copy="$top/copies/s1"
  log="$top/copies/s1.log"

  # The kit's shared library, as a repository of its own pushed to a bare
  # origin, mounted in the project by a url relative to the project's origin.
  git init --quiet --bare -b main "$top/kit-remote.git"
  git init --quiet -b main "$top/kit-work"
  cp -R "$part/../lib" "$top/kit-work/lib"
  git -C "$top/kit-work" add lib
  git -C "$top/kit-work" commit --quiet -m "kit"
  git -C "$top/kit-work" push --quiet "$top/kit-remote.git" main

  git init --quiet --bare -b main "$top/project-remote.git"
  git init --quiet -b main "$project"
  git -C "$project" remote add origin "$top/project-remote.git"
  git -C "$project" -c protocol.file.allow=always submodule --quiet add ../kit-remote.git tools/kit
  git -C "$project" commit --quiet -m "kit mounted"
  git -C "$project" push --quiet origin main
}

make_copy() {
  local -a left_out=() kept=()
  refresh_copy "$project" "$copy" "$log" "$COPY_AT_PINS" left_out kept
}

@test "a kit in a copy that the make made reads a setting from the config file of the project the record names" {
  mkdir "$project/plans"
  printf 'AIDK_PLANS=plans\n' >"$project/aidk-config.env"
  make_copy
  write_copy_record "$copy" "$project" "" "" s1
  [ -d "$copy/tools/kit/.git" ]
  [ ! -e "$copy/aidk-config.env" ]
  cd "$top/elsewhere" || return
  # shellcheck disable=SC2016 # The inner shell expands its own argument.
  run --separate-stderr bash -c '. "$1/lib/readers/config.sh" && get_config_path AIDK_PLANS' _ "$copy/tools/kit"
  [ "$status" -eq 0 ]
  [ "$output" = "$project/plans" ]
  [ -z "$stderr" ]
}
