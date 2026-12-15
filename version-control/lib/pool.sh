# shellcheck shell=bash
# The pool: the folder that holds the copies, one folder of it for each kind
# of copy, so a copy of one kind never passes for a copy of another. Expects
# the hold text library sourced.

# Makes the pool's folder for the kind given where it is missing, and prints
# its path with no link in it. Takes the pool's absolute path and the kind, a
# word held to the holders' pattern, so it climbs out of no folder. Status 1,
# printing nothing, for a pool given as a relative path, a kind that is no
# such word, or a folder that cannot be made.
#
# The pool itself is made where missing, as only the default pool can be: the
# config reader refuses a pool a project set that does not exist. It is made
# one level only, so a mistyped path never grows a chain of folders. Two makes
# at the same instant both pass: the one that loses the race finds the folder.
make_copies_folder() {
  local pool="$1" kind="$2" folder
  [[ "$pool" == /* ]] || return 1
  is_hold_name "$kind" || return 1
  folder="${pool%/}/$kind"
  [ -d "$pool" ] || mkdir -- "$pool" 2>/dev/null || [ -d "$pool" ] || return 1
  [ -d "$folder" ] || mkdir -- "$folder" 2>/dev/null || [ -d "$folder" ] || return 1
  (cd -- "$folder" && pwd -P)
}
