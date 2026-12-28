# A throwaway project for the organizer's suites: a briefs folder with its four
# level folders, a clock pinned to one moment, and helpers that write briefs,
# drafts and marks. Loaded by the suites, never run alone.
#
# The project holds one commit from the start, as a project in use does, so
# an action's commit has a commit to stand on. Git reads no config but the
# suite's own: a home of its own for the inherited global level, and no
# system level.

# Every suite runs against a project of its own, never the one the suite is
# run from: a copy of the kit, its organizer and its shared library, is laid
# as a plain folder into a throwaway git project, and the suites run the laid
# copy, which serves only the project it lies in. They run from a folder that
# is not the project root, so a path read from the working directory instead
# of the root shows up as a failure.
setup_project() {
  local top
  top="$(cd "$BATS_TEST_TMPDIR" && pwd -P)"
  project="$top/project"
  kit="$project/tools/kit"
  export HOME="$top/home"
  export GIT_CONFIG_NOSYSTEM=1
  export GIT_AUTHOR_NAME=suite GIT_AUTHOR_EMAIL=suite@example.invalid
  export GIT_COMMITTER_NAME=suite GIT_COMMITTER_EMAIL=suite@example.invalid
  mkdir -p "$HOME"
  git init --quiet -b main "$project"
  git -C "$project" commit --quiet --allow-empty -m first
  mkdir -p "$kit"
  cp -R "$BATS_TEST_DIRNAME/.." "$kit/organizer"
  cp -R "$BATS_TEST_DIRNAME/../../lib" "$kit/lib"
  cp -R "$BATS_TEST_DIRNAME/../../version-control" "$kit/version-control"
  script="$kit/organizer/bin/organizer.sh"
  lib="$kit/organizer/lib"
  # shellcheck source=../lib/words.sh
  . "$lib/words.sh"
  # shellcheck source=../lib/levels.sh
  . "$lib/levels.sh"
  plans="$project/aidk-plans"
  marks="$project/aidk-organizer/taken"
  input="$top/input.md"
  mkdir -p "$plans"/{p1-critical,p2-required,p3-conditional,p4-optional,p5-delayed} "$top/elsewhere"
  cd "$top/elsewhere" || return
  # The organizer asks the clock through `date` alone, so a `date` of the
  # suite's own, first on the path of the organizer only, pins every age and
  # every since. Not on the suite's own path: bats times its tests with `date`.
  fakebin="$BATS_TEST_TMPDIR/fakebin"
  mkdir -p "$fakebin"
  now="2026-10-04T21:30:00Z"
  printf '#!/usr/bin/env bash\nprintf "%%s\\n" "%s"\n' "$now" >"$fakebin/date"
  chmod +x "$fakebin/date"
}

# Every level with its meaning, as a refusal names them: "<name> (<meaning>)",
# parted by semicolons. The names and meanings are read off the kit's level
# list, so a reworded meaning needs no change in the suites.
level_meanings() {
  local entry joined=""
  for entry in "${BRIEF_LEVELS[@]}"; do
    joined+="${entry%%=*} (${entry#*=}); "
  done
  printf '%s' "${joined%; }"
}

# The organizer, run with the pinned clock.
organizer() {
  PATH="$fakebin:$PATH" "$script" "$@"
}

# A brief in one of the briefs folder's levels: level, name, summary, after,
# touches, creates, each list written as the header holds it, and, where
# given, the session that wrote it. The level folder is made where it is
# missing.
brief() {
  local writer=""
  [ -z "${7:-}" ] || writer="written-by: $7"$'\n'
  mkdir -p "$plans/$1"
  printf -- '---\nsummary: %s\nafter: %s\ntouches: %s\ncreates: %s\n%s---\n\n# %s\n\nBody.\n' \
    "$3" "$4" "$5" "$6" "$writer" "$2" >"$plans/$1/$2.md"
}

# A draft in one of the levels: level, name, summary, and, where given, the
# session that wrote it; nothing else in its header but the mark.
draft() {
  local writer=""
  [ -z "${4:-}" ] || writer="written-by: $4"$'\n'
  mkdir -p "$plans/$1"
  printf -- '---\nsummary: %s\ndraft: true\n%s---\n\n# %s\n\nThe item.\n' \
    "$3" "$writer" "$2" >"$plans/$1/$2.md"
}

# The file a new draft's summary and text are handed in by, holding the text
# given and a line end; the draft command is given its path, $input.
hand_in() {
  printf '%s\n' "$1" >"$input"
}

# A mark: brief, session, since.
mark() {
  mkdir -p "$marks"
  printf 'session: %s\nsince: %s\n' "$2" "$3" >"$marks/$1"
}

# A folder under the project root, for touches and creates to name.
place() {
  mkdir -p "$project/$1"
}

# The briefs folder, committed as it stands.
commit_plans() {
  git -C "$project" add --all -- "$plans"
  git -C "$project" commit --quiet -m "$1"
}

# A bare repository as the project's origin, holding the project's main as it
# stands; origin_refs reads back every ref it holds.
add_origin() {
  origin="$BATS_TEST_TMPDIR/origin"
  git init --quiet --bare -b main "$origin"
  git -C "$project" remote add origin "$origin"
  git -C "$project" push --quiet origin main
  # shellcheck disable=SC2034 # Read by the suites that load this.
  origin_before="$(origin_refs)"
}

origin_refs() {
  git -C "$origin" for-each-ref --format='%(refname) %(objectname)'
}
