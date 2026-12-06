#!/usr/bin/env bash
# A brief's steps: its `## Steps` section, read from its file, and how many of
# its steps carry a built mark. Sourced, never executed.

# --- Transforms.

# How many of a brief's steps are built, and how many it has, as
# "<built> <all>", from the text of its Steps section as read_steps_section
# hands it.
#
# A step is a line that opens, unindented, with a number and a full stop; a
# letter or more may follow the number (`8b.`), as a step split after it was
# written is numbered. A list nested in a step is the step's parts, never
# steps of their own.
#
# A step is built where its own text has a sentence opening with `Built` and a
# date (`Built 2026-11-28 (...)`, `Built (2026-11-08; ...)`). Its own text
# leaves out the parts nested in it. The step's first words, after its number
# and any bold title, count as a sentence's opening. A part's mark sits in the
# part and a half-built step reads `Half built` or `Partly built`, so neither
# counts the step built. The date is asked for because a sentence such as
# "Built in pieces, in order." opens with the word too and says nothing is
# built yet.
derive_steps_built() {
  awk '
    function finish() {
      if (!open) return
      all++
      if (own ~ /(^|\n|[.!?:][*)]*[ \t\n]+)Built[ \t\n]+[(]?[0-9][0-9][0-9][0-9]-[0-9][0-9]-[0-9][0-9]/) built++
      open = 0
    }
    /^[0-9]+[a-z0-9]*\.([ \t]|$)/ {
      finish()
      open = 1
      nested = 0
      own = $0
      sub(/^[0-9]+[a-z0-9]*\.[ \t]*/, "", own)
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
    END { finish(); printf "%d %d\n", built + 0, all + 0 }
  ' <<<"$1"
}

# --- Reads.

# The text of a brief's `## Steps` section: every line after its heading, up
# to the next heading of the same level or above; nothing where the brief has
# none. A file that cannot be read is refused with a non-zero status, never
# read as a brief with no steps.
read_steps_section() {
  awk '
    /^## Steps[ \t]*$/ { inside = 1; next }
    inside && /^##?[ \t]/ { exit }
    inside
  ' "$1"
}
