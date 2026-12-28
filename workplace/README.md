# workplace

The kit's part for working apart: sessions that each work in a copy of the
project of their own, and the paths those sessions still use together.

It reads the kit's settings only through the kit's config reader, and finds
the project from where the kit sits, never from its caller. It names no
project and no path of a project's own: every path it knows comes from the
kit's settings, from where the kit lies, or from Claude Code's own files.

Its list of shared and locked paths is the one such list. Each part of it
that leaves paths out of a copy, guards an edit or writes Claude Code's
settings reads this list, never one of its own. A path that lies outside
the project is in no row, as no copy could hold it.

Needs nothing but `bash`, `git` and a `realpath` that takes `-m`, as GNU
coreutils' does.
