# shellcheck shell=bash
# A repository's origin: the one url its config names, where git itself says
# a push or a read goes, and the branch the origin names as its default.

# Prints the url the repository's config names for its origin. Status 1,
# printing nothing, unless it names exactly one, not empty and holding no line
# break. The config is read whole, NUL-separated, never through a command
# substitution. So an empty second value, which clears git's url list, shows
# as a second one, and a url ending in a line break is never taken for the url
# without it.
get_origin_url() {
  local repo="$1"
  local -a urls=()
  # shellcheck disable=SC2312 # The read's status is waited for below: its values may hold line breaks.
  mapfile -d '' urls < <(git -C "$repo" config -z --get-all remote.origin.url 2>/dev/null)
  wait "$!" || return 1
  [ "${#urls[@]}" -eq 1 ] && [ -n "${urls[0]}" ] && [[ "${urls[0]}" != *$'\n'* ]] || return 1
  printf '%s\n' "${urls[0]}"
}

# Fills the array the caller names with the urls git says a push to origin
# goes to, given push, or a read from it, given fetch. Status 1 where git fails
# to say.
#
# git answers from the same url list its push or fetch walks, so the answer
# holds whatever shapes that list: a push url, a second url, a rewrite from any
# level of config, or a cleared list that falls back to a legacy remotes file
# or to the remote's name. A url worked out here from the config would miss
# whichever of those it did not copy. Read by lines, never through a command
# substitution, which drops the trailing line breaks that tell a url ending in
# one apart.
read_origin_urls() {
  local repo="$1" side="$2"
  # The locals carry a prefix, so the caller's array name never meets one.
  local -n origin_sent="$3"
  local -a origin_flags=(--all)
  origin_sent=()
  [ "$side" = push ] && origin_flags+=(--push)
  # The array is the caller's, filled through its name; the read's status is
  # waited for below.
  # shellcheck disable=SC2034,SC2312
  mapfile -t origin_sent < <(git -C "$repo" remote get-url "${origin_flags[@]}" origin 2>/dev/null)
  wait "$!" || return 1
}

# Prints the branch the origin names as its default, without its refs/heads/
# prefix. Status 1, printing nothing, where the origin cannot be read, names
# no branch, or names one git would refuse as a branch name. Asks the origin
# itself on every call: a local note of the origin's default branch can be
# rewritten by whoever runs the command.
read_origin_default_branch() {
  local repo="$1" line name=""
  local -a lines=()
  # shellcheck disable=SC2312 # The read's status is waited for below.
  mapfile -t lines < <(git -C "$repo" ls-remote --symref origin HEAD 2>/dev/null)
  wait "$!" || return 1
  for line in "${lines[@]}"; do
    case "$line" in
      "ref: refs/heads/"*$'\t'HEAD)
        # Two answers name no one branch.
        [ -z "$name" ] || return 1
        name="${line#"ref: refs/heads/"}"
        name="${name%$'\t'HEAD}"
        ;;
    esac
  done
  [ -n "$name" ] || return 1
  git check-ref-format "refs/heads/$name" || return 1
  printf '%s\n' "$name"
}
