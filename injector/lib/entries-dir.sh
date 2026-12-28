#!/usr/bin/env bash
# Where the rules and the shapes live — in one place, so the stages cannot
# drift on it. Which files count as their entries is the collection reader's
# to say. Sourced, never executed.
. "$(dirname "${BASH_SOURCE[0]}")/../../lib/readers/config.sh"

# Where the rules live is the project's to say, through the kit's config: a
# project may bring its own rulebook, and the one the kit ships is a preset it
# falls back on, not a part of its machinery. Unlike other folders the kit
# reads, the rules are required, so a missing one is not made silent here: the
# path is forwarded all the same, and the digest refuses the turn over it. The
# shapes are looked up and required the same way. A config file the reader
# refuses fails either lookup, with the reader's own reason already on stderr;
# a caller must let that failure end it, or the operator is shown the wrong
# reason.
rules_dir() {
  get_config_path AIDK_RULES
}

shapes_dir() {
  get_config_path AIDK_SHAPES
}
