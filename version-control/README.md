# version-control

The kit's general git tools, for the project the kit lies in and the
sub-repositories that project mounts.

It names no project, package manager or file outside the kit, and knows
nothing of how sessions share or split their work. It finds the project
from where the kit sits, never from its caller. It acts on no repository
but the project and the sub-repositories the project's committed
`.gitmodules` names. The push sends only a repository's default branch,
as its origin names it, to the one url recorded for that origin, and
never forces. No line it prints carries a url. It removes a copy only
where it finds no unsaved work there, unless its caller asks for the copy
gone whatever it holds, and a copy it cannot read holds work.

A copy is named for its holder, in the pool's folder for its kind of copy,
and is made whole or not at all. A clean copy is the pushed work whole. A
take never refreshes one that stands, and a clean copy goes at its free
whatever it holds, or at a later take once the program that asked for it
has ended.

Its commit takes the paths its caller names, in the one repository named,
and commits nothing else: whatever else stands staged or changed there
stays as it was. It takes no lock of the kit's, as its caller holds one, and
it never pushes.

Its library is its published side: other parts of the kit and the
project may source any file in it. Each function there takes what it
needs as arguments. The finding of the repository the kit lies in, and
the clearing of the git variables a caller hands down, are the kit's
shared library's, not this part's.

Needs nothing but `bash`, `git` and `flock`, and, to see whether a process
works inside a copy, Linux's process table and GNU `find`.
