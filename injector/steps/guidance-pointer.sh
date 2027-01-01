#!/usr/bin/env bash
# Name where the project's written guidance lives, so an agent builds as it
# says by default instead of working it out from the code around it. The
# location only — the entries are read when something is built, which is why
# this costs three lines a turn instead of the collection's full text.
# Whether the folder is named, passed over in silence or refused is the
# pointed collection's to decide.
#
# Usage: <guidance-dir>
set -euo pipefail
shopt -s inherit_errexit

here="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
tool_root="$(cd "$here/.." && pwd)"
. "$tool_root/lib/pointed-collection.sh"

point_at_collection "${1:-}" \
  "Written guidance lives in: ${1:-}" \
  "Read the entry that covers what you build before you build it. It is the default, not a law: the operator's word, the discussion and the brief win over it."
