#!/usr/bin/env bash
# Pushes one repository's default branch to its origin: the project the kit
# lies in, or a sub-repository the project's committed .gitmodules names.
#
#   push-main.sh <path>    a path from the project's root, or . for the project
#
# Status: git's own once the push runs; 1 for a refusal, with a one-line
# reason on stderr that never carries a url, since a url may hold a
# credential.
#
# The project is found from where this script sits, never from the caller's
# folder or from an argument: a project may let sessions run this one command
# without asking, and that command must not let its caller choose what it
# pushes. Typed in another copy of the project, the same text runs that
# copy's script and pushes that copy.
set -euo pipefail
shopt -s inherit_errexit

here="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd -P)"
. "$here/../lib/words.sh"
. "$here/../lib/stopping.sh"
. "$here/../../lib/readers/git-variables.sh"
. "$here/../../lib/readers/kit-project.sh"
. "$here/../lib/repository.sh"
. "$here/../lib/committed-modules.sh"
. "$here/../lib/relative-urls.sh"
. "$here/../lib/origin.sh"
. "$here/../lib/push.sh"

[ "$#" -eq 1 ] || refuse_push push_usage_note
project="$(find_kit_repository)" || refuse_push push_project_not_found_note
push_default_branch "$project" "$1"
