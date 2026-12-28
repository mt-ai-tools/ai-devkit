bats_require_minimum_version 1.5.0

# Behavior tests for the clean copies' command: a take, a list, a free of
# whatever a copy holds, the frees refused, the after-copy command, a failed
# make that leaves no copy and says no url, two takes at once, and the sweep
# a take runs first, which leaves alone what another take's make writes beside
# the copies.
#
# Each test builds a throwaway project with a bare origin of its own and one
# sub-repository mounted by a relative url, both pushed, and lays the kit's
# version control and shared library into it as a plain folder, so the
# command finds that project. The command runs from a folder outside the
# project, and the pool is the default one, beside the project. A stand-in
# Claude Code program is bash started through a link named as the real
# program is, so the kernel names its process so.

setup() {
  # Git reads no config but the suite's own: a home of its own for the
  # inherited global level, and no system level.
  export HOME="$BATS_TEST_TMPDIR/home"
  export GIT_CONFIG_NOSYSTEM=1
  export GIT_TERMINAL_PROMPT=0
  export GIT_AUTHOR_NAME=suite GIT_AUTHOR_EMAIL=suite@example.invalid
  export GIT_COMMITTER_NAME=suite GIT_COMMITTER_EMAIL=suite@example.invalid
  top="$(cd "$BATS_TEST_TMPDIR" && pwd -P)"
  mkdir -p "$HOME" "$top/elsewhere" "$top/bin"
  part="$BATS_TEST_DIRNAME/.."
  . "$part/lib/words.sh"
  . "$part/../lib/readers/copy-record.sh"
  . "$part/lib/hold-text.sh"
  . "$part/lib/copy-record.sh"
  . "$part/lib/copy-steps.sh"
  . "$part/lib/asking-program.sh"
  bash_program="$(command -v bash)"
  ln -s "$bash_program" "$top/bin/$ASKING_PROGRAM_NAME"
  stand_in="$top/bin/$ASKING_PROGRAM_NAME"
  started=()

  project="$top/project"
  project_remote="$top/project-remote.git"
  module_remote="$top/one-remote.git"
  git init --quiet --bare -b main "$project_remote"
  git init --quiet --bare -b main "$module_remote"

  git init --quiet -b main "$top/module-work"
  echo "module as pushed" >"$top/module-work/file.txt"
  git -C "$top/module-work" add file.txt
  git -C "$top/module-work" commit --quiet -m "module work"
  git -C "$top/module-work" push --quiet "$module_remote" main

  git init --quiet -b main "$project"
  git -C "$project" remote add origin "$project_remote"
  git -C "$project" -c protocol.file.allow=always submodule --quiet add ../one-remote.git mods/one
  echo "project as pushed" >"$project/notes.txt"
  git -C "$project" add notes.txt
  git -C "$project" commit --quiet -m "project work"
  git -C "$project" push --quiet origin main

  mkdir -p "$project/tools/kit/version-control"
  cp -R "$part/bin" "$part/lib" "$project/tools/kit/version-control/"
  cp -R "$part/../lib" "$project/tools/kit/"
  script="$project/tools/kit/version-control/bin/clean-copy.sh"
  clean="$top/aidk-copies/clean"
  cd "$top/elsewhere" || return
}

teardown() {
  local pid
  for pid in "${started[@]}"; do
    kill "$pid" 2>/dev/null || true
  done
}

clean_copy() {
  run --separate-stderr "$script" "$@"
}

# A refusal saying what the word prints, called with the arguments after it:
# status 1, that one line on stderr, nothing on stdout.
refused_saying() {
  local reason expected
  reason="$("$@")"
  expected="$(version_control_refused_note "$CLEAN_COPY_NAME" "$reason")"
  [ "$status" -eq 1 ]
  [ "$stderr" = "$expected" ]
  [ -z "$output" ]
}

# The copy stands whole: a repository holding what is pushed, with its record.
stands() {
  local notes record
  notes="$(<"$1/notes.txt")"
  [ "$notes" = "project as pushed" ]
  record="$(copy_record_path "$1")"
  [ -f "$record" ]
}

# Nothing of the copy is left but its log.
gone() {
  local record
  [ ! -e "$1" ]
  record="$(copy_record_path "$1")"
  [ ! -e "$record" ]
}

# Waits until the file is there; status 1 after about a minute.
wait_for_file() {
  local tries=0
  until [ -e "$1" ]; do
    tries=$((tries + 1))
    [ "$tries" -lt 6000 ] || return 1
    sleep 0.01
  done
}

# Writes the copy's record again, as the make wrote it but naming the program
# given, or none.
record_program() {
  local text changed
  text="$(read_copy_record "$1")"
  changed="$(copy_record_changed "$text")"
  write_copy_record "$1" "$project" "$2" "$changed" "${1##*/}"
}

# Starts a sleep that lives until teardown, and sets program to it as
# "<process id> <start time>". Its output goes nowhere, so the suite never
# waits for it.
start_running_program() {
  sleep 600 >/dev/null 2>&1 &
  started+=("$!")
  program="$! $(read_process_start "$!")"
}

@test "a take with no after-copy command set prints the path of a copy in the clean copies' folder" {
  clean_copy take s1
  [ "$status" -eq 0 ]
  [ "$output" = "$clean/s1" ]
  [ -z "$stderr" ]
  stands "$clean/s1"
  module_file="$(<"$clean/s1/mods/one/file.txt")"
  [ "$module_file" = "module as pushed" ]
  text="$(read_copy_record "$clean/s1")"
  recorded="$(copy_record_project "$text")"
  [ "$recorded" = "$project" ]
  named="$(copy_record_holders "$text")"
  [ "$named" = s1 ]
}

@test "a list names each copy with its holder, and whether the program that asked for it runs" {
  "$script" take s1
  "$script" take s2
  record_program "$clean/s1" ""
  start_running_program
  record_program "$clean/s2" "$program"
  clean_copy list
  [ "$status" -eq 0 ]
  unnamed="$(clean_copy_unnamed_line_output "$clean/s1" s1)"
  running="$(clean_copy_running_line_output "$clean/s2" s2)"
  expected="$unnamed"$'\n'"$running"
  [ "$output" = "$expected" ]
}

@test "a free removes a copy that holds unsaved work, whole" {
  "$script" take s1
  echo "not committed" >"$clean/s1/notes.txt"
  git -C "$clean/s1/mods/one" commit --quiet --allow-empty -m "not pushed"
  clean_copy free "$clean/s1" s1
  [ "$status" -eq 0 ]
  [ -z "$output" ]
  [ -z "$stderr" ]
  gone "$clean/s1"
  log="$(copy_log_path "$clean/s1")"
  [ ! -e "$log" ]
}

@test "a free by another holder is refused, and the copy kept" {
  "$script" take s1
  clean_copy free s1 s2
  refused_saying clean_copy_held_by_other_note "$clean/s1" s1 s2
  stands "$clean/s1"
}

@test "a free of a copy that lies in another folder of the pool is refused, and the copy kept" {
  "$script" take s1
  mkdir "$top/aidk-copies/sessions"
  mv "$clean/s1" "$clean/s1.record" "$top/aidk-copies/sessions/"
  "$script" take s1
  clean_copy free "$top/aidk-copies/sessions/s1" s1
  refused_saying clean_copy_not_a_copy_note
  stands "$top/aidk-copies/sessions/s1"
  stands "$clean/s1"
}

@test "a take runs the after-copy command once inside the copy, with the copy's path as its one argument" {
  # shellcheck disable=SC2016 # The command's own shell expands these.
  printf '#!/bin/sh\necho "$PWD|$#|$1" >>"%s"\necho "after-copy said this"\necho made >made.txt\n' "$top/after-calls" >"$project/after.sh"
  chmod +x "$project/after.sh"
  printf 'AIDK_VERSION_CONTROL_AFTER_COPY=after.sh\n' >"$project/aidk-config.env"
  clean_copy take s1
  [ "$status" -eq 0 ]
  [ "$output" = "$clean/s1" ]
  calls="$(<"$top/after-calls")"
  [ "$calls" = "$clean/s1|1|$clean/s1" ]
  log="$(copy_log_path "$clean/s1")"
  grep -qx "after-copy said this" "$log"
  made="$(<"$clean/s1/made.txt")"
  [ "$made" = made ]
}

@test "a take whose after-copy command fails fails naming the log, and leaves no copy" {
  printf '#!/bin/sh\nexit 3\n' >"$project/after.sh"
  chmod +x "$project/after.sh"
  printf 'AIDK_VERSION_CONTROL_AFTER_COPY=after.sh\n' >"$project/aidk-config.env"
  clean_copy take s1
  log="$(copy_log_path "$clean/s1")"
  subject="$(copy_project_subject_log)"
  reason="$(copy_after_copy_step_log "$subject")"
  expected="$(version_control_failed_note "$CLEAN_COPY_NAME" "$reason" "$log")"
  [ "$status" -eq 1 ]
  [ -z "$output" ]
  [ "$stderr" = "$expected" ]
  gone "$clean/s1"
  [ -f "$log" ]
}

@test "a take whose make fails says no origin url, where the url carries a credential" {
  git -C "$project" remote set-url origin "https://suite:s3cret-token@127.0.0.1:9/project.git"
  clean_copy take s1
  [ "$status" -eq 1 ]
  [ -n "$stderr" ]
  [[ "$stderr$output" != *s3cret-token* ]]
  [[ "$stderr$output" != *127.0.0.1* ]]
  gone "$clean/s1"
}

@test "two takes at once for one holder make one copy" {
  "$script" take s1 >"$top/first.out" 2>&1 &
  first=$!
  "$script" take s1 >"$top/second.out" 2>&1 &
  second=$!
  made=0
  wait "$first" && made=$((made + 1))
  wait "$second" && made=$((made + 1))
  [ "$made" -eq 1 ]
  stands "$clean/s1"
  copies=("$clean"/*/)
  [ "${#copies[@]}" -eq 1 ]
}

@test "a take sweeps the copy whose holder is gone, and leaves the one whose holder runs and the one that names no program" {
  "$stand_in" "$script" take gone >/dev/null
  text="$(read_copy_record "$clean/gone")"
  program="$(copy_record_program "$text")"
  [ -n "$program" ]
  # shellcheck disable=SC2016 # The stand-in's own bash expands these.
  # The stand-in becomes the sleep, keeping its id and start time, so the
  # teardown's kill ends it; its output goes nowhere, so the suite never waits
  # for it.
  "$stand_in" -c '"$1" take runs >/dev/null && touch "$2" && exec sleep 600' _ "$script" "$top/runs-taken" >/dev/null 2>&1 &
  started+=("$!")
  wait_for_file "$top/runs-taken"
  "$script" take unnamed >/dev/null
  record_program "$clean/unnamed" ""
  clean_copy take next
  [ "$status" -eq 0 ]
  gone "$clean/gone"
  stands "$clean/runs"
  stands "$clean/unnamed"
  stands "$clean/next"
}

# Puts a stand-in for the program named first on the PATH. The first time the
# stand-in's arguments match the pattern given, it runs a take for another
# holder, whose sweep runs then, before it runs the real program.
sweep_when_called() {
  local program="$1" pattern="$2" real
  real="$(command -v "$program")"
  mkdir -p "$top/stand-ins"
  # shellcheck disable=SC2016 # The stand-in's own bash expands these.
  {
    printf '#!%s\n' "$bash_program"
    printf 'if [[ "$*" == %s ]] && mkdir %q 2>/dev/null; then\n' "$pattern" "$top/swept"
    printf '  %q take other >/dev/null 2>&1\n' "$script"
    printf 'fi\n'
    printf 'exec %q "$@"\n' "$real"
  } >"$top/stand-ins/$program"
  chmod +x "$top/stand-ins/$program"
  export PATH="$top/stand-ins:$PATH"
}

@test "a sweep while a take fetches its sub-repositories leaves the take whole" {
  sweep_when_called git "*/s1/mods/one\ fetch\ *"
  clean_copy take s1
  [ "$status" -eq 0 ]
  [ -d "$top/swept" ]
  stands "$clean/s1"
  stands "$clean/other"
}

@test "a sweep while a take writes its record leaves the take whole" {
  sweep_when_called mv "*\ $clean/s1.record"
  clean_copy take s1
  [ "$status" -eq 0 ]
  [ -d "$top/swept" ]
  stands "$clean/s1"
  stands "$clean/other"
}

@test "a holder whose name would lie at a copy's log or record is refused" {
  "$script" take s1
  for holder in s1.log s1.record; do
    clean_copy take "$holder"
    refused_saying copy_name_bad_note "$COPY_LOG_SUFFIX" "$COPY_RECORD_SUFFIX"
  done
  stands "$clean/s1"
}
