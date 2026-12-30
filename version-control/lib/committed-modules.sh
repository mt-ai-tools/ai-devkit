# shellcheck shell=bash
# The sub-repositories a repository's committed .gitmodules names. Read from
# the commit checked out, never the working-tree file: other sessions edit
# that file, and an entry nobody has committed is not yet a sub-repository the
# project agreed to.

# Fills the two associative arrays the caller names, each keyed by an entry's
# name: the path the entry records, and the url it records where it records
# one. Status 1 where the file cannot be read, or where a path or url holds a
# line break. No real one does, and a caller that forwards a value through a
# command substitution drops a trailing one unseen.
#
# git's own messages go to stderr as they come, for the caller to keep or
# drop. A read that failed is refused whatever it read first: git lists the
# entries above a line it cannot parse, then fails.
# shellcheck disable=SC2034 # The arrays are the caller's, filled through their names.
read_committed_module_entries() {
  local entries_repo="$1" entries_entry entries_key entries_value entries_name
  # The locals carry a prefix, so the caller's array names never meet one.
  local -n entries_paths="$2" entries_urls="$3"
  local -a entries_all=()
  entries_paths=()
  entries_urls=()
  # Paths and urls come from one read, so both come from the same committed
  # version. Every entry is listed and picked out here: asked for keys by
  # pattern, git gives the same status for a file it cannot read as for one
  # naming no sub-repository.
  # shellcheck disable=SC2312 # The read's status is waited for below: its entries hold NULs, which no variable can.
  mapfile -d '' entries_all < <(git -C "$entries_repo" config -z --blob HEAD:.gitmodules --list)
  wait "$!" || return 1
  for entries_entry in "${entries_all[@]}"; do
    entries_key="${entries_entry%%$'\n'*}"
    entries_value="${entries_entry#*$'\n'}"
    # A name may itself hold dots, so only the key's first and last parts are
    # cut away.
    entries_name="${entries_key#submodule.}"
    case "$entries_key" in
      submodule.*.path | submodule.*.url)
        [[ "$entries_value" != *$'\n'* ]] || return 1
        ;;
    esac
    case "$entries_key" in
      submodule.*.path) entries_paths["${entries_name%.path}"]="$entries_value" ;;
      submodule.*.url) entries_urls["${entries_name%.url}"]="$entries_value" ;;
    esac
  done
}

# Fills the second associative array the caller names with each path of the
# first, which maps entries' names to paths, mapped back to its entry's name.
# Status 1, with the array left empty, where a path is empty or named twice: a
# path named twice has no one entry of its own.
index_committed_paths() {
  local -n index_paths="$1" index_names="$2"
  local index_name index_path
  index_names=()
  for index_name in "${!index_paths[@]}"; do
    index_path="${index_paths[$index_name]}"
    if [ -z "$index_path" ] || [ -n "${index_names[$index_path]+set}" ]; then
      index_names=()
      return 1
    fi
    index_names["$index_path"]="$index_name"
  done
}

# Fills the associative array the caller names with each path the committed
# .gitmodules names, mapped to the url it records there, or to empty where it
# records none. Status 1, with the array left empty, where the file cannot be
# read, holds a line break in a path or url, names an empty path, or names one
# path twice.
# shellcheck disable=SC2034 # The arrays are filled through their names.
read_committed_module_urls() {
  local urls_repo="$1" urls_path
  local -n urls_out="$2"
  local -A urls_paths=() urls_by_name=() urls_names=()
  urls_out=()
  read_committed_module_entries "$urls_repo" urls_paths urls_by_name || return 1
  index_committed_paths urls_paths urls_names || return 1
  for urls_path in "${!urls_names[@]}"; do
    urls_out["$urls_path"]="${urls_by_name[${urls_names[$urls_path]}]-}"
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

# Prints the commit that the repository's commit pins at the path: the commit
# given third, else the checked-out one. Status 1, printing nothing, where the
# path is not a pinned sub-repository, or the commit cannot be read. Only an
# exact entry of the tree counts, so a path read from the committed file never
# reaches outside the repository.
read_pinned_commit() {
  # An empty commit given is refused, never read as the checked-out one.
  local - repo="$1" path="$2" commit="${3-HEAD}" entry meta
  set -o pipefail
  entry="$(git -C "$repo" ls-tree -z "$commit^{commit}" -- "$path" 2>/dev/null | tr '\0' '\n')" || return 1
  [[ "$entry" != *$'\n'* ]] || return 1
  meta="${entry%%$'\t'*}"
  [ "${entry#*$'\t'}" = "$path" ] || return 1
  [[ "$meta" == "160000 commit "* ]] || return 1
  printf '%s\n' "${meta#160000 commit }"
}
