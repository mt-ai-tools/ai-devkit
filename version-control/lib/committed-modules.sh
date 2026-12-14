# shellcheck shell=bash
# The sub-repositories a repository's committed .gitmodules names. Read from
# the commit checked out, never the working-tree file: other sessions edit
# that file, and an entry nobody has committed is not yet a sub-repository the
# project agreed to.

# Fills the associative array the caller names with each path the committed
# .gitmodules names, mapped to the url it records there, or to empty where it
# records none. Status 1, with the array left empty, where the file cannot be
# read, names an empty path, or names one path twice: a path named twice has
# no one url of its own. Status 1 too where a path or url holds a line break.
# No real one does, and a caller that forwards a value through a command
# substitution drops a trailing one unseen.
#
# git's own messages go to stderr as they come, for the caller to keep or
# drop. A read that failed is refused whatever it read first: git lists the
# entries above a line it cannot parse, then fails.
read_committed_module_urls() {
  local modules_repo="$1" modules_entry modules_key modules_value modules_name modules_path
  # The locals carry a prefix, so the caller's array name never meets one.
  local -n modules_urls="$2"
  local -a modules_entries=()
  local -A modules_paths=() modules_urls_by_name=()
  modules_urls=()
  # Paths and urls come from one read, so both come from the same committed
  # version. Every entry is listed and picked out here: asked for keys by
  # pattern, git gives the same status for a file it cannot read as for one
  # naming no sub-repository.
  # shellcheck disable=SC2312 # The read's status is waited for below: its entries hold NULs, which no variable can.
  mapfile -d '' modules_entries < <(git -C "$modules_repo" config -z --blob HEAD:.gitmodules --list)
  wait "$!" || return 1
  for modules_entry in "${modules_entries[@]}"; do
    modules_key="${modules_entry%%$'\n'*}"
    modules_value="${modules_entry#*$'\n'}"
    case "$modules_key" in
      submodule.*.path | submodule.*.url)
        [[ "$modules_value" != *$'\n'* ]] || return 1
        ;;
    esac
    case "$modules_key" in
      submodule.*.path) modules_paths["${modules_key%.path}"]="$modules_value" ;;
      submodule.*.url) modules_urls_by_name["${modules_key%.url}"]="$modules_value" ;;
    esac
  done
  for modules_name in "${!modules_paths[@]}"; do
    modules_path="${modules_paths[$modules_name]}"
    if [ -z "$modules_path" ] || [ -n "${modules_urls[$modules_path]+set}" ]; then
      modules_urls=()
      return 1
    fi
    modules_urls["$modules_path"]="${modules_urls_by_name[$modules_name]-}"
  done
}

# Prints the url the repository's committed .gitmodules records for a path.
# Status 1, printing nothing, where no entry holds that path, where it records
# no url, or where the file cannot be read.
get_committed_module_url() {
  local repo="$1" wanted="$2"
  local -A urls=()
  read_committed_module_urls "$repo" urls 2>/dev/null || return 1
  # bash takes no empty key in an associative array.
  [ -n "$wanted" ] && [ -n "${urls[$wanted]-}" ] || return 1
  printf '%s\n' "${urls[$wanted]}"
}
