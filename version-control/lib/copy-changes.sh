# shellcheck shell=bash
# The files a copy holds that its repositories have not committed, in the
# project and in every sub-repository a make brought up. A file git ignores
# is no change. Expects the kit's git variables reader and the repository
# library sourced, and the copy sub-repositories library, for the words a
# standing takes.

# Whether the folder holds anything, a hidden file included.
holds_anything() (
  local -a inside=()
  shopt -s nullglob dotglob
  inside=("$1"/*)
  [ "${#inside[@]}" -gt 0 ]
)

# Every repository of the copy as a path from its root, the project as ".",
# one per line: the project, and each folder that a repository of the copy
# pins a sub-repository at, theirs included. A folder that is missing or
# empty holds nothing to lose. Status 1, printing nothing, where any cannot be
# read, a pinned folder that holds files but no repository of its own among
# them.
#
# Not git's own walk of sub-repositories: it skips a sub-repository whose
# repository is broken as one never brought up, and git run in that folder
# reads the repository around it, so its work would go unseen.
read_copy_repositories() {
  local copy="$1" repo lead entry path out=""
  local -a pending=(.) entries=()
  is_own_repository "$copy" || return 1
  while [ "${#pending[@]}" -gt 0 ]; do
    repo="${pending[0]}"
    pending=("${pending[@]:1}")
    out+="$repo"$'\n'
    lead=""
    [ "$repo" = . ] || lead="$repo/"
    # shellcheck disable=SC2312 # The read's status is waited for below: its paths may hold line breaks.
    mapfile -d '' entries < <(git --no-optional-locks -C "$copy/$repo" ls-files -z --stage 2>/dev/null)
    wait "$!" || return 1
    for entry in "${entries[@]}"; do
      [[ "$entry" == "160000 "* ]] || continue
      path="$lead${entry#*$'\t'}"
      [ -d "$copy/$path" ] || continue
      holds_anything "$copy/$path" || continue
      is_own_repository "$copy/$path" || return 1
      pending+=("$path")
    done
  done
  printf '%s' "$out"
}

# Where sub-repositories stand on their origins' default branches, each one's
# pointer differs from its pin from the make on, so a moved pointer is no
# change. At their pins a moved pointer is one, as a commit would record it.
# Changes inside a sub-repository are read in the sub-repository itself.
to_ignored_sub_repository_changes() {
  if [ "$1" = "$COPY_AT_PINS" ]; then
    printf 'dirty\n'
  else
    printf 'all\n'
  fi
}

# The mark a changed file carries: the hash of its content, "gone" for a file
# deleted, "present" for what is no plain file. Status 1 where the content
# cannot be read.
read_change_mark() {
  local repo="$1" file="$2"
  if [ -f "$repo/$file" ] && [ ! -L "$repo/$file" ]; then
    git --no-optional-locks -C "$repo" hash-object -- "$file" 2>/dev/null
  elif [ -e "$repo/$file" ] || [ -L "$repo/$file" ]; then
    printf 'present\n'
  else
    printf 'gone\n'
  fi
}

# Every file changed or untracked in each repository of the copy, one per
# line as "<mark> <path from the copy's root>", as the record beside a copy
# keeps what its make left changed. A file changed again after carries
# another mark. Takes the copy and the standing of its sub-repositories.
# Status 1, printing nothing, where any repository cannot be read or the
# standing is no standing, so a caller fails closed.
#
# Runs in a subshell of its own, so the git variables it clears stay set in
# the caller's shell.
read_copy_changes() (
  local copy="$1" standing="$2" ignored repos repo lead file mark out=""
  local -a files=() untracked=()
  clear_inherited_git_variables || exit 1
  is_copy_standing "$standing" || exit 1
  ignored="$(to_ignored_sub_repository_changes "$standing")"
  repos="$(read_copy_repositories "$copy" 2>/dev/null)" || exit 1
  while IFS= read -r repo; do
    lead=""
    [ "$repo" = . ] || lead="$repo/"
    # shellcheck disable=SC2312 # The read's status is waited for below: its paths may hold line breaks.
    mapfile -d '' files < <(git --no-optional-locks -C "$copy/$repo" diff -z --name-only --ignore-submodules="$ignored" HEAD -- 2>/dev/null)
    wait "$!" || exit 1
    # shellcheck disable=SC2312 # As above.
    mapfile -d '' untracked < <(git --no-optional-locks -C "$copy/$repo" ls-files -z --others --exclude-standard 2>/dev/null)
    wait "$!" || exit 1
    for file in "${files[@]}" "${untracked[@]}"; do
      mark="$(read_change_mark "$copy/$repo" "$file")" || exit 1
      out+="$mark $lead$file"$'\n'
    done
  done <<<"$repos"
  printf '%s' "$out"
)

# The paths of the changes given that the make did not leave, one per line.
# Takes the changes and what the make left changed, each as
# read_copy_changes prints them.
to_unsaved_files() {
  local changes="$1" left="$2" line
  local -A made=()
  if [ -n "$left" ]; then
    while IFS= read -r line; do
      [ -z "$line" ] || made["$line"]=1
    done <<<"$left"
  fi
  [ -n "$changes" ] || return 0
  while IFS= read -r line; do
    [ -n "${made[$line]+set}" ] || printf '%s\n' "${line#* }"
  done <<<"$changes"
}
