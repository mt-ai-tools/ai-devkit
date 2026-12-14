# version-control

The kit's general git tools, for the project the kit lies in and the
sub-repositories that project mounts.

It names no project, package manager or file outside the kit, and knows
nothing of how sessions share or split their work. It finds the project
from where the kit sits, never from its caller. It acts on no repository
but the project and the sub-repositories the project's committed
`.gitmodules` names. The push sends only a repository's default branch,
as its origin names it, to the one url recorded for that origin, and
never forces. No line it prints carries a url.

Its library is its published side: other parts of the kit and the
project may source any file in it. Each function there takes what it
needs as arguments.

Needs nothing but `bash` and `git`.
