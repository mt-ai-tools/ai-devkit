bats_require_minimum_version 1.5.0

# Behavior tests for the command records reader: what a command prints is read
# into the caller's array record by record, NUL-ended or by lines, exactly as
# mapfile reads it, an empty last record kept; the command's own status is
# handed back with what it printed; a run that hands no status back is
# refused.

setup() {
  # shellcheck source=../readers/command-records.sh
  . "$BATS_TEST_DIRNAME/../readers/command-records.sh"
}

@test "reads NUL-ended records as printed, a line break and an empty record kept" {
  local -a read=()
  read_command_records read '' printf 'one\0two\nlines\0\0last'
  [ "${#read[@]}" -eq 4 ]
  [ "${read[0]}" = one ]
  [ "${read[1]}" = $'two\nlines' ]
  [ -z "${read[2]}" ]
  [ "${read[3]}" = last ]
}

@test "reads lines, an empty last line kept and a last line without its break read" {
  local -a ended=() unended=()
  read_command_records ended $'\n' printf 'one\ntwo\n\n'
  [ "${#ended[@]}" -eq 3 ]
  [ "${ended[0]}" = one ]
  [ "${ended[1]}" = two ]
  [ -z "${ended[2]}" ]
  read_command_records unended $'\n' printf 'one\ntwo'
  [ "${#unended[@]}" -eq 2 ]
  [ "${unended[1]}" = two ]
}

@test "reads nothing printed as no records" {
  local -a read=(left)
  read_command_records read '' true
  [ "${#read[@]}" -eq 0 ]
}

@test "hands back the command's own status, with what it printed" {
  local -a read=()
  local status=0
  read_command_records read $'\n' bash -c 'echo kept; exit 3' || status=$?
  [ "$status" -eq 3 ]
  [ "${#read[@]}" -eq 1 ]
  [ "${read[0]}" = kept ]
}

@test "refuses a run that hands no status back" {
  local -a read=()
  # The command ends the shell that runs it, before that shell hands its
  # status down.
  run -1 read_command_records read '' bash -c 'printf "printed\0"; kill -9 "$PPID"'
}

@test "refuses a run whose last record is a number when no status is handed back" {
  local -a read=()
  # The command prints a last record that reads as a status, then ends the
  # shell that runs it, before that shell writes the status.
  run -1 read_command_records read '' bash -c 'printf "x\0000\0"; kill -9 "$PPID"'
}
