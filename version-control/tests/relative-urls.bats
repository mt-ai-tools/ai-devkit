bats_require_minimum_version 1.5.0

# Behavior tests for a sub-repository's url as git resolves it: each kind of
# origin url and recorded url, every value spelled as git 2.53's submodule init
# notes it, and the urls git refuses to resolve refused.

setup() {
  . "$BATS_TEST_DIRNAME/../lib/relative-urls.sh"
}

# The url resolves, given the origin url, to the one expected.
resolves_to() {
  local base="$1" url="$2" expected="$3"
  run --separate-stderr resolve_module_url "$base" "$url"
  [ "$status" -eq 0 ]
  [ "$output" = "$expected" ]
}

refused() {
  run --separate-stderr resolve_module_url "$1" "$2"
  [ "$status" -eq 1 ]
  [ -z "$output" ]
}

@test "each ../ cuts one folder off a path origin, and ./ cuts none" {
  resolves_to /srv/a/b.git ../c.git /srv/a/c.git
  resolves_to /srv/a/b.git ./c.git /srv/a/b.git/c.git
  resolves_to /srv/a/b.git .././../c.git /srv/c.git
}

@test "one trailing slash is cut from the origin url and from the recorded url" {
  resolves_to /srv/a/b.git/ ../c.git /srv/a/c.git
  resolves_to /srv/a/b.git ../c.git/ /srv/a/c.git
}

@test "a host's url loses its last folders, and its host once the folders are gone" {
  resolves_to https://h.example/org/b.git ../../x/c.git https://h.example/x/c.git
  resolves_to https://h.example/b.git ../../c.git https://c.git
}

@test "a host:path origin is cut back to its colon, and the rest joins with the colon" {
  resolves_to git@h.example:org/b.git ../c.git git@h.example:org/c.git
  resolves_to git@h.example:org/b.git ../../c.git git@h.example:c.git
  resolves_to git@h.example:b.git ../../c.git .:c.git
}

@test "an absolute origin cut past its root leaves the rest relative" {
  resolves_to /b.git ../../c.git c.git
}

@test "a relative origin stays relative" {
  resolves_to b.git ../c.git c.git
  resolves_to ../up/b.git ../c.git ../up/c.git
}

@test "a url that is not relative comes back as it is" {
  resolves_to /srv/a/b.git /srv/x/c.git /srv/x/c.git
  resolves_to /srv/a/b.git git@h.example:c.git git@h.example:c.git
}

@test "a relative origin with fewer folders than the url's ../ steps is refused" {
  refused b.git ../../c.git
  refused ../up/b.git ../../../c.git
}

@test "an empty origin url is refused" {
  refused "" ../c.git
}
