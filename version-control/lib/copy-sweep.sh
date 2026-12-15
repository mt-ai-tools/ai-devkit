# shellcheck shell=bash
# The sweep of one kind's copies: each copy whose holder's program has ended
# is removed, and each folder that a make cut short left without a record.
# Expects the copy make, copy make hold, copy removal and asking program
# libraries sourced, with what each of them expects.

# Removes the copy's folder where no record lies beside it, as a make cut
# short leaves it: a make writes the record last. Called only under the
# copy's make hold, so no make is at work on it. Takes the folder and the
# name.
clear_unrecorded_copy() {
  local copy="$1/$2" record
  [ -e "$copy" ] || [ -L "$copy" ] || return 0
  record="$(copy_record_path "$copy")"
  [ ! -e "$record" ] && [ ! -L "$record" ] || return 0
  rm -rf -- "$copy"
}

# Whether the copy's record names the project given and a program that has
# ended. A record that names no program never counts: such a copy goes only
# by its name.
is_copy_holder_gone() {
  local project="$1" copy="$2" text recorded program pid start
  text="$(read_copy_record "$copy")" || return 1
  recorded="$(copy_record_project "$text")"
  [ "$recorded" = "$project" ] || return 1
  program="$(copy_record_program "$text")"
  [ -n "$program" ] || return 1
  read -r pid start <<<"$program"
  is_program_gone "$pid" "$start"
}

# Sweeps the kind's folder, each copy under its make hold. Takes the project,
# the folder with no link in it, the standing, how the removal treats unsaved
# work, and the process id the holds are taken for. Says nothing: a copy it
# cannot hold or remove stays for the next sweep.
sweep_copies() {
  local project="$1" folder="$2" standing="$3" how="$4" pid="$5" entry name text
  for entry in "$folder"/*; do
    name="${entry##*/}"
    is_copy_name "$name" || continue
    text="$(hold_copy_make "$folder" "$name" "$pid")" || continue
    clear_unrecorded_copy "$folder" "$name"
    if is_copy_holder_gone "$project" "$entry"; then
      remove_copy "$project" "$folder" "$entry" "$standing" "$how" >/dev/null || true
    fi
    release_copy_make "$folder" "$name" "$text" || true
  done
}
