# shellcheck shell=bash
# A sub-repository's url as git resolves it from the one its repository's
# .gitmodules records: a relative one against the url of that repository's
# origin.
#
# This follows git's own rule, relative_url() in git's source, as git's
# submodule init applies it when it notes a sub-repository's url in the config;
# checked case by case against the init of git 2.53. It is written out here
# because git offers no command that resolves without writing: init and sync
# write the config, and the helper that only resolved, `git submodule--helper
# resolve-relative-url`, is gone from git. A change to any line below makes a
# push of a sub-repository compare against a url git would not use.

# Whether git reads the url as relative to the repository's origin: one that
# starts ./ or ../, as git's submodule init checks.
is_relative_module_url() {
  [[ "$1" == ./* || "$1" == ../* ]]
}

# Whether git reads the url as a local path rather than a host's: it holds no
# colon, or a slash before its first colon.
is_local_url() {
  [[ "$1" != *:* || "${1%%:*}" == */* ]]
}

# Prints the url git notes for a recorded url, given the origin url of the
# repository that records it. Status 1, printing nothing, where the origin
# url is empty or git would refuse to resolve: a relative origin url with more
# ../ steps than it has folders.
resolve_module_url() {
  local base="$1" url="$2" relative=0 after_colon=0 resolved
  if ! is_local_url "$url" || [[ "$url" == /* ]]; then
    printf '%s\n' "$url"
    return 0
  fi
  [ -n "$base" ] || return 1
  # One trailing slash only, as git cuts.
  base="${base%/}"
  if is_local_url "$base" && [[ "$base" != /* ]]; then
    relative=1
    [[ "$base" == ./* || "$base" == ../* ]] || base="./$base"
  fi
  # Each ../ cuts the origin url's last folder, or, where no slash is left,
  # its part after the last colon, as in host:path; then the rest joins with
  # that colon. An absolute origin url cut past its root becomes . and goes
  # on, as git's does.
  while :; do
    if [[ "$url" == ../* ]]; then
      url="${url#../}"
      if [[ "$base" == */* ]]; then
        base="${base%/*}"
      elif [[ "$base" == *:* ]]; then
        base="${base%:*}"
        after_colon=1
      elif [ "$relative" -eq 1 ] || [ "$base" = . ]; then
        return 1
      else
        base=.
      fi
    elif [[ "$url" == ./* ]]; then
      url="${url#./}"
    else
      break
    fi
  done
  if [ "$after_colon" -eq 1 ]; then
    resolved="$base:$url"
  else
    resolved="$base/$url"
  fi
  [[ "$url" != */ ]] || resolved="${resolved%/}"
  printf '%s\n' "${resolved#./}"
}
