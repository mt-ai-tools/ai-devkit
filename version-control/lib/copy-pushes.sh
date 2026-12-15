# shellcheck shell=bash
# Whether a copy's repositories push. A make or refresh refuses pushes in each
# repository it brings up, whatever a caller had opened before; a caller that
# wants a copy to push opens the whole copy after it.

# A push url nothing can reach, so a push from a copy fails unless its caller
# opened the copy. The push of the default branch refuses it too, as it is not
# the origin's one url.
#
# git stops at an rsync: url before any other reading of it: "git-over-rsync is
# no longer supported". Any other form can be reached. A plain word is a path
# from the folder git runs in, and a <transport>:: or unknown scheme runs the
# git-remote-<transport> program the PATH finds.
COPY_PUSH_REFUSED_URL="rsync:copies-never-push"

refuse_repository_pushes() {
  git -C "$1" config remote.origin.pushurl "$COPY_PUSH_REFUSED_URL"
}

# git config ends 5 where the key was not set, which leaves pushes open too.
open_repository_pushes() {
  git -C "$1" config --unset-all remote.origin.pushurl || [ "$?" -eq 5 ]
}

# Each runs in the copy and in every sub-repository a make brought up, theirs
# included, walked by git's own walk: a make registers each sub-repository it
# brings up, as git's own update would. Status other than 0 where one fails,
# the walk stopping there.

close_copy_pushes() {
  local copy="$1"
  refuse_repository_pushes "$copy" || return 1
  # The url goes in through the environment, as the walk's command is one
  # string read by a shell of git's own.
  # shellcheck disable=SC2016 # Expanded by that shell, not this one.
  COPY_PUSH_REFUSED_URL="$COPY_PUSH_REFUSED_URL" git -C "$copy" submodule --quiet foreach --recursive \
    'git config remote.origin.pushurl "$COPY_PUSH_REFUSED_URL"'
}

open_copy_pushes() {
  local copy="$1"
  open_repository_pushes "$copy" || return 1
  git -C "$copy" submodule --quiet foreach --recursive \
    'git config --unset-all remote.origin.pushurl || test "$?" -eq 5'
}
