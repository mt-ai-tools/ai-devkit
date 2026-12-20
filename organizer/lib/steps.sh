#!/usr/bin/env bash
# A brief's steps: its `## Steps` section, read from its file, and which of its
# steps carry a built mark. Sourced, never executed.
. "$(dirname "${BASH_SOURCE[0]}")/sections.sh"

# --- Transforms.

# Each of a brief's steps, in order, one "<number> <built>" line each, from
# the text of its Steps section as read_steps_section hands it: the number as
# the step writes it before its full stop, and built 1 or 0.
#
# A step is a numbered item, as a brief's sections read one. A list nested in
# a step is the step's parts, never steps of their own.
#
# A step is built where its own text has a sentence opening with `Built` and a
# date (`Built 2026-11-28 (...)`, `Built (2026-11-08; ...)`). Its own text
# leaves out the parts nested in it. The step's first words, after its number
# and any bold title, count as a sentence's opening. A part's mark sits in the
# part and a half-built step reads `Half built` or `Partly built`, so neither
# counts the step built. The date is asked for because a sentence such as
# "Built in pieces, in order." opens with the word too and says nothing is
# built yet.
derive_step_marks() {
  awk -v item="$BRIEF_ITEM_PATTERN" '
    function finish() {
      if (!open) return
      built = own ~ /(^|\n|[.!?:][*)]*[ \t\n]+)Built[ \t\n]+[(]?[0-9][0-9][0-9][0-9]-[0-9][0-9]-[0-9][0-9]/
      printf "%s %d\n", number, built
      open = 0
    }
    $0 ~ item {
      finish()
      open = 1
      nested = 0
      number = substr($0, 1, index($0, ".") - 1)
      own = substr($0, index($0, ".") + 1)
      sub(/^[ \t]*/, "", own)
      next
    }
    !open { next }
    /^[ \t]*$/ { own = own "\n"; next }
    {
      match($0, /^[ \t]*/)
      indent = RLENGTH
      text = substr($0, indent + 1)
      # Unindented text that is no step ends the list of steps.
      if (indent == 0) { finish(); next }
      # A nested part runs on, more deeply indented than its own first line.
      if (nested && indent > nested_at) next
      if (text ~ /^([-*+]|[0-9]+[a-z0-9-]*[.)]|[(][a-z0-9]+[)])[ \t]/) {
        nested = 1
        nested_at = indent
        next
      }
      nested = 0
      own = own "\n" text
    }
    END { finish() }
  ' <<<"$1"
}

# How many of a brief's steps are built, and how many it has, as
# "<built> <all>", from the text of its Steps section, as derive_step_marks
# reads each step.
derive_steps_built() {
  local marks
  marks="$(derive_step_marks "$1")"
  awk '
    NF { all++; built += $2 }
    END { printf "%d %d\n", built + 0, all + 0 }
  ' <<<"$marks"
}

# Whether the brief's step of that number is built, from the text of its Steps
# section: 0 where it is, 1 where it holds no built mark, and 2 where no step
# of the brief carries the number. A number two steps carry is built only
# where both are: which of them was meant cannot be told.
derive_step_built() {
  local marks
  [[ "$2" =~ ^[0-9]+[a-z0-9]*$ ]] || return 2
  marks="$(derive_step_marks "$1")"
  # Compared as text: as numbers, 08 would be step 8.
  awk -v step="$2" '
    $1 "" == step "" { found = 1; if (!$2) unbuilt = 1 }
    END { exit !found ? 2 : unbuilt ? 1 : 0 }
  ' <<<"$marks"
}

# --- Reads.

# The text of a brief's `## Steps` section: every line after its heading, up
# to the next heading of the same level or above; nothing where the brief has
# none. A file that cannot be read is refused with a non-zero status, never
# read as a brief with no steps.
read_steps_section() {
  awk -v steps="^## ${BRIEF_STEPS_HEADING}[ \t]*$" -v heading="$BRIEF_HEADING_PATTERN" '
    $0 ~ steps { inside = 1; next }
    inside && $0 ~ heading { exit }
    inside
  ' "$1"
}
