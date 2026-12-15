# shellcheck shell=bash
# The sub-repositories of a copy, and theirs, each brought to the pushed state.
# Expects the words, origin, repository, committed modules, copy steps, copy
# pushes, copy fetches, copy left out and copy repository libraries sourced.

# Where a copy's sub-repositories stand: at the commits their repository pins,
# as git's own update leaves them, or each on its origin's default branch. The
# words are the ones the kit's setting takes, so a caller hands that setting's
# word on as it reads it.
COPY_AT_PINS=pinned
COPY_ON_DEFAULT_BRANCH=default-branch

is_copy_standing() {
  [ "$1" = "$COPY_AT_PINS" ] || [ "$1" = "$COPY_ON_DEFAULT_BRANCH" ]
}

# The subject a step names for the repository at the prefix: the project at
# none, else the sub-repository at the prefix's path.
copy_subject_at() {
  if [ -z "$1" ]; then
    copy_project_subject_log
  else
    copy_sub_repository_subject_log "${1%/}"
  fi
}

# Whether the repository's sparse checkout leaves the path out.
is_left_out_of() {
  local entry
  entry="$(git -C "$1" ls-files -t -- ":(literal)$2" 2>/dev/null)" || return 1
  [[ "$entry" == "S "* ]]
}

# Has git read the url of each sub-repository at the paths given, a relative
# one against the repository's own origin, and note it in the repository's
# config, as git's own update does before it clones.
register_sub_repositories() {
  local repo="$1"
  shift
  GIT_LITERAL_PATHSPECS=1 git -C "$repo" submodule --quiet init -- "$@" &&
    GIT_LITERAL_PATHSPECS=1 git -C "$repo" submodule --quiet sync -- "$@"
}

# Prints the url git noted for the sub-repository named. Status 1, printing
# nothing, unless it noted exactly one, not empty and holding no line break.
read_registered_url() {
  local repo="$1" name="$2"
  local -a urls=()
  # shellcheck disable=SC2312 # The read's status is waited for below: its values may hold line breaks.
  mapfile -d '' urls < <(git -C "$repo" config -z --get-all "submodule.$name.url" 2>/dev/null)
  wait "$!" || return 1
  [ "${#urls[@]}" -eq 1 ] && [ -n "${urls[0]}" ] && [[ "${urls[0]}" != *$'\n'* ]] || return 1
  printf '%s\n' "${urls[0]}"
}

# The repository at the path under the source folder, where one of its own
# stands there; nothing where none does, or no source folder is given.
disk_source() {
  local source="$1" path="$2"
  if [ -n "$source" ] && is_own_repository "$source/$path"; then
    printf '%s\n' "$source/$path"
  fi
}

# Whether a branch of the repository's origin holds the commit, as the last
# fetch saw it.
is_on_origin() {
  local repo="$1" commit="$2" refs
  git -C "$repo" cat-file -e "$commit^{commit}" 2>/dev/null || return 1
  refs="$(git -C "$repo" for-each-ref --count=1 --contains "$commit" refs/remotes/origin/ 2>/dev/null)" || return 1
  [ -n "$refs" ]
}

# Checks out the commit the repository above pins, detached, as git's own
# update does. Only a pin a branch of the origin holds: the commit may also
# lie among the objects cloned from the disk, and a copy stands on what is
# pushed alone. Takes the log, the repository above, the path and the subject.
check_out_pin() {
  local log="$1" repo="$2" path="$3" what="$4" pin
  pin="$(read_pinned_commit "$repo" "$path")" || fail_copy "$log" copy_sub_repository_not_pinned_note "$what"
  is_on_origin "$repo/$path" "$pin" || fail_copy "$log" copy_pin_not_on_origin_note "$what"
  run_copy_step "$log" copy_check_out_pin_step_log "$what" -- git -C "$repo/$path" checkout --quiet --force --detach "$pin"
}

# Brings every sub-repository the repository's committed .gitmodules names to
# the pushed state, then theirs, each level once the level above stands, as a
# sub-repository's own .gitmodules is read from what it checks out. One the
# repository's sparse checkout leaves out is left alone.
#
# Each is cloned from the repository at the same path under the source folder
# where one stands there, and from its origin only where none does: one
# mounted since the disk was last updated. Then every one is pointed at its
# origin and fetched, whether cloned now or kept from an earlier make: an
# origin's branches move with no commit of the repository above to tell of it.
#
# Takes the log, the repository, its source folder on the disk (empty where
# the disk holds none), the prefix its paths take from the copy's root, the
# standing, then the patterns a clear keeps.
# shellcheck disable=SC2034 # The arrays read below are filled through their names.
refresh_sub_repositories() {
  local log="$1" repo="$2" source="$3" prefix="$4" standing="$5"
  local path url from i what repo_what
  local -A paths_by_name=() urls_by_name=() names=()
  local -a sorted=() paths=() froms=() made=()
  shift 5
  git -C "$repo" cat-file -e HEAD:.gitmodules 2>/dev/null || return 0
  repo_what="$(copy_subject_at "$prefix")"
  # A read that failed would leave the sub-repositories as an earlier make
  # left them, and the copy handed out as if it stood at the pushed state.
  if ! read_committed_module_entries "$repo" paths_by_name urls_by_name 2>>"$log" ||
    ! index_committed_paths paths_by_name names; then
    fail_copy "$log" copy_read_gitmodules_note "$repo_what"
  fi
  # In path order, so the log reads the same at every make. No path holds a
  # line break, as the read above refuses one.
  # shellcheck disable=SC2312 # The sort's status is waited for below.
  mapfile -t sorted < <(printf '%s\n' "${!names[@]}" | LC_ALL=C sort)
  wait "$!" || fail_copy "$log" copy_read_gitmodules_note "$repo_what"
  for path in "${sorted[@]}"; do
    [ -n "$path" ] || continue
    what="$(copy_sub_repository_subject_log "$prefix$path")"
    [ -n "${urls_by_name[${names[$path]}]-}" ] || fail_copy "$log" copy_sub_repository_no_url_note "$what"
    # Only a path the tree pins, which keeps a path from the committed file
    # from reaching outside the copy.
    read_pinned_commit "$repo" "$path" >/dev/null || fail_copy "$log" copy_sub_repository_not_pinned_note "$what"
    is_left_out_of "$repo" "$path" && continue
    paths+=("$path")
  done
  [ "${#paths[@]}" -gt 0 ] || return 0
  run_copy_step "$log" copy_register_step_log "$repo_what" -- register_sub_repositories "$repo" "${paths[@]}"
  for path in "${paths[@]}"; do
    what="$(copy_sub_repository_subject_log "$prefix$path")"
    url="$(read_registered_url "$repo" "${names[$path]}")" || fail_copy "$log" copy_sub_repository_no_url_note "$what"
    from="$(disk_source "$source" "$path")"
    froms+=("$from")
    if is_own_repository "$repo/$path"; then
      made+=(0)
    else
      # What stands there is no repository of its own: the empty folder a
      # checkout leaves for a pin, or a clone cut short.
      rm -rf -- "${repo:?}/$path"
      if [ -n "$from" ]; then
        run_copy_step "$log" copy_clone_from_disk_step_log "$what" -- git clone --quiet --no-checkout -- "$from" "$repo/$path"
      else
        run_copy_step "$log" copy_clone_from_origin_step_log "$what" -- git clone --quiet --no-checkout -- "$url" "$repo/$path"
      fi
      made+=(1)
    fi
    point_copy_at_origin "$log" "$repo/$path" "$url" "$what"
  done
  fetch_sub_repositories "$log" "$repo" "$prefix" "${paths[@]}"
  for i in "${!paths[@]}"; do
    path="${paths[$i]}"
    what="$(copy_sub_repository_subject_log "$prefix$path")"
    if [ "${made[$i]}" -eq 1 ]; then
      run_copy_step "$log" copy_drop_branches_step_log "$what" -- drop_local_branches "$repo/$path"
    fi
    if [ "$standing" = "$COPY_AT_PINS" ]; then
      check_out_pin "$log" "$repo" "$path" "$what"
    else
      check_out_default_branch "$log" "$repo/$path" "$what"
    fi
    clear_working_tree "$log" "$repo/$path" "$what" "$@"
    refresh_sub_repositories "$log" "$repo/$path" "${froms[$i]}" "$prefix$path/" "$standing" "$@"
  done
}
