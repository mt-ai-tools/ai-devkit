#!/usr/bin/env bash
# Where the conventions collection lives — in one place, so the stages cannot
# drift on it. Which files count as its entries is the collection reader's to
# say. Sourced, never executed.
. "$(dirname "${BASH_SOURCE[0]}")/../../lib/readers/config.sh"

# Where the collection lives is the project's to say, through the kit's
# config; the default is a folder under the project root. This is the one
# place in the injector that asks: everything else is handed the result. A
# default folder that is missing comes back all the same, and the pointer
# stays silent over it; a config file the reader refuses fails this lookup
# with the reader's own reason, and a caller must let that failure end it.
conventions_dir() {
	get_config_path AIDK_CONVENTIONS
}
