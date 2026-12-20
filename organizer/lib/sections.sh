#!/usr/bin/env bash
# A brief's sections, as the brief-writer's shape lays a brief out: its header,
# a section for each heading, and inside the Decisions and the Steps a part for
# each numbered item. Sourced, never executed.
. "$(dirname "${BASH_SOURCE[0]}")/../../lib/readers/header.sh"

# The two headings whose numbered items are parts of their own, by the
# heading's words.
BRIEF_DECISIONS_HEADING="Decisions"
BRIEF_STEPS_HEADING="Steps"

# A numbered item of those two: a line that opens, unindented, with a number
# and a full stop. A letter or more may follow the number (`8b.`), as an item
# split after it was written is numbered. Given to awk as a value, where a
# backslash would be read as an escape, so the full stop stands in brackets.
BRIEF_ITEM_PATTERN='^[0-9]+[a-z0-9]*[.]([ \t]|$)'

# A section's heading: one or two `#` and a space. A deeper heading is a part
# of the section it stands in.
BRIEF_HEADING_PATTERN='^##?[ \t]'

# --- Reads.

# Each part of a brief that differs between two of its files, the text kept
# first and the text that stands now second, one "<kind><US><value>" line each,
# in the order the parts come in the kept text, then any part only the new
# text holds; nothing where every part reads the same. The kind is `header`
# for the header and anything before the first heading, `heading` with the
# heading's words for any other section, and `decision` or `step` with the
# item's number for a numbered item. A part that one text lacks differs.
#
# A file that cannot be read is refused with awk's non-zero status. Control
# characters are taken out of a heading's words, so a value never holds the
# separator, nor anything that would break the line it is said in.
read_changed_sections() {
  awk -v US="$HEADER_US" -v item="$BRIEF_ITEM_PATTERN" -v heading="$BRIEF_HEADING_PATTERN" \
    -v decisions="$BRIEF_DECISIONS_HEADING" -v steps="$BRIEF_STEPS_HEADING" '
    FNR == 1 {
      side = (FILENAME == ARGV[1]) ? 1 : 2
      part = "header" US
      numbered = ""
      section = ""
    }
    $0 ~ heading {
      section = $0
      sub(/^##?[ \t]+/, "", section)
      sub(/[ \t#]+$/, "", section)
      gsub(/[[:cntrl:]]/, "", section)
      part = "heading" US section
      numbered = section == decisions ? "decision" : section == steps ? "step" : ""
      add()
      next
    }
    numbered != "" && $0 ~ item {
      part = numbered US substr($0, 1, index($0, ".") - 1)
    }
    # Unindented text that is no item ends the list, and stands in the section.
    numbered != "" && $0 !~ item && $0 ~ /^[^ \t]/ {
      part = "heading" US section
    }
    { add() }
    function add() {
      if (!(part in seen)) { seen[part] = 1; order[++count] = part }
      text[side, part] = text[side, part] $0 "\n"
    }
    END {
      for (i = 1; i <= count; i++)
        if (text[1, order[i]] != text[2, order[i]]) print order[i]
    }
  ' "$1" "$2"
}
