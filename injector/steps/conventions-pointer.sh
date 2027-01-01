#!/usr/bin/env bash
# Name where the project's conventions live, so an agent follows the written
# ones instead of rediscovering or reinventing them. The location only — the
# entries are read when a decision actually needs one, which is why this costs
# three lines a turn instead of the collection's full text. Whether the folder
# is named, passed over in silence or refused is the pointed collection's to
# decide.
#
# Usage: <conventions-dir>
set -euo pipefail
shopt -s inherit_errexit

here="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
tool_root="$(cd "$here/.." && pwd)"
. "$tool_root/lib/pointed-collection.sh"

# The moment named is any of the three, not writing alone: an agent proposing
# or asking about something it has not yet built reads "shaping" as "writing"
# and skips the entry, and the operator then has to answer a question the
# entry had already settled.
point_at_collection "${1:-}" \
  "Written conventions live in: ${1:-}" \
  "Read the entry that covers what you are shaping before you shape it, propose it or ask about it."
