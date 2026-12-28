# shellcheck shell=bash
# How the project's sessions work: all in the project's one folder, or each
# in a copy of its own. Expects the kit's config reader sourced.

# The words are the ones the kit's setting takes, so a caller compares the
# mode it reads with these.
# shellcheck disable=SC2034 # Read by the callers that source this.
WORKPLACE_SHARED_WORK=shared
# shellcheck disable=SC2034 # Read by the callers that source this.
WORKPLACE_SPREAD_WORK=spread

# --- Reads: they look at the world and change nothing.

# Prints the project's mode, one of the words above. Where the kit's settings
# cannot be read, the reader's own line is the refusal.
get_workplace_mode() {
  get_config_word AIDK_WORKPLACE
}
