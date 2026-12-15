# shellcheck shell=bash
# The push of a repository's default branch to its origin, and nothing else:
# the project itself, or a sub-repository its committed .gitmodules names.
#
# Expects the words, git variables, repository, committed modules, relative
# urls and origin libraries sourced.
#
# A project may let sessions run its push without asking. Every check below
# then stands between that leave and a push somewhere other than the
# repository's recorded origin: loosening one reopens it. An allow entry that
# took git's own push with a wildcard matched git options before `push`
# (`-c remote.origin.pushurl=<any server>`, `-c core.sshCommand=<any
# program>`), which is why the push takes a path and no option.

# Says on stderr, in the push's frame, what the word named prints, called with
# the arguments after it, and exits: called inside the push, it ends only the
# push's subshell.
refuse_push() {
  local reason
  reason="$("$@")"
  version_control_refused_note "$VERSION_CONTROL_PUSH_NAME" "$reason" >&2
  exit 1
}

# Pushes the repository at the path, . for the project, to its origin's
# default branch. Given a commit's full id, which must lie on that branch, it
# pushes that commit rather than the branch as it stands: a caller that checked
# one commit sends that one, never one landed while it checked.
#
# Status: git's own once the push runs; 1 for a refusal, with one line on
# stderr that never carries a url.
#
# Runs in a subshell of its own, so its refusals end only the push, and the
# git variables it clears stay set in the caller's shell.
push_default_branch() (
  local project="$1" path="$2" commit="${3-}" repo recorded base expected head branch pushed
  local -a sent=()
  clear_inherited_git_variables || refuse_push push_git_variables_unreadable_note
  # Never read as an option: an argument shaped like one is what a wildcard
  # allow entry let through.
  [[ "$path" != -* ]] || refuse_push push_path_option_shaped_note

  if [ "$path" = "." ]; then
    repo="$project"
    # Nothing committed records the project's own url, so its push is held to
    # the one url its config names.
    expected="$(get_origin_url "$repo")" || refuse_push push_origin_not_one_url_note
  else
    recorded="$(get_committed_module_url "$project" "$path")" || refuse_push push_path_not_sub_repository_note
    expected="$recorded"
    if is_relative_module_url "$recorded"; then
      # Against the project's one origin url, where its own push goes. git
      # itself resolves against the checked-out branch's remote, origin unless
      # set, and against its own folder where that remote names no url; a
      # project whose origin is not one url is refused here instead.
      base="$(get_origin_url "$project")" || refuse_push push_relative_url_unresolved_note
      expected="$(resolve_module_url "$base" "$recorded")" || refuse_push push_relative_url_unresolved_note
    fi
    repo="$project/$path"
  fi
  # A folder that is no repository of its own leaves git reading the one
  # around it, which may be the project, and would push that.
  is_own_repository "$repo" || refuse_push push_not_own_repository_note

  read_origin_urls "$repo" push sent || refuse_push push_push_url_unreadable_note
  [ "${#sent[@]}" -eq 1 ] && [ "${sent[0]}" = "$expected" ] || refuse_push push_push_url_not_origin_note
  # The default branch is asked of origin by git's read of it, so the read must
  # reach the same one url: a rewrite for reads alone would let another
  # server name the branch pushed.
  read_origin_urls "$repo" fetch sent || refuse_push push_fetch_url_unreadable_note
  [ "${#sent[@]}" -eq 1 ] && [ "${sent[0]}" = "$expected" ] || refuse_push push_fetch_url_not_origin_note

  head="$(git -C "$repo" symbolic-ref --quiet HEAD 2>/dev/null)" || refuse_push push_not_on_branch_note
  # Asked after every check that needs no network.
  branch="$(read_origin_default_branch "$repo")" || refuse_push push_default_branch_unreadable_note
  [ "$head" = "refs/heads/$branch" ] || refuse_push push_not_on_default_branch_note

  pushed="refs/heads/$branch"
  if [ -n "$commit" ]; then
    # A full id only, so nothing a caller hands in is read as an option or a
    # revision expression.
    [[ "$commit" =~ ^[0-9a-f]{40}([0-9a-f]{24})?$ ]] || refuse_push push_commit_not_on_branch_note
    git -C "$repo" merge-base --is-ancestor "$commit" "refs/heads/$branch" 2>/dev/null || refuse_push push_commit_not_on_branch_note
    pushed="$commit"
  fi

  push_folder_note "$repo" "$branch"
  # Both sides of the refspec spelled in full: given a bare branch name, git
  # maps it through remote.origin.push (`refs/heads/main:refs/heads/other`
  # sends it to another branch on origin), while an explicit `src:dst` leaves
  # nothing to map.
  git -C "$repo" push origin "$pushed:refs/heads/$branch"
)
