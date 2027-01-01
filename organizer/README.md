# organizer

The keeper of a project's briefs and drafts: which briefs are ready,
waiting or taken, and the one writer of a new brief.

It keeps no order of the work and ranks nothing itself. A brief it
cannot vouch for is shown as a problem, never offered as work. Only a
ready brief or a draft can be taken. A draft, work written short,
is never offered; it may be taken to be built as small work.

It changes only its own marks and the briefs and drafts a command
names. The brief writer adds only the one new brief and the waits the
operator's yes named.

Each command that writes a brief, a draft or a mark runs under one lock
of the project's, and commits what it changed: every file of the briefs
folder that carries the name of a brief the command names, whole as it
stands, and nothing else. It commits through the version-control part's
commit of named paths, and never pushes. A file that git ignores, or
that lies outside the project's repository, is written and not
committed. The reading commands and the frees take no lock and commit
nothing.

The commands that only commit run under the same lock and write no
file: a session edits the record with its own tools, and the command
commits it whole as it stands. Each commits a brief once a step's built
mark is written, a brief written or rewritten with every brief that
waits on it, the briefs named, the conventions' files named, the
guidance files named, or the config file. A convention's or a guidance
file is named by its name in its folder, and a link there is refused.
Each takes a one-line message of the session's own, which follows the
commit's subject.

A new draft's summary and text come from a file the command names. The
command reads nothing from its standard input.

Each turn, a session holding a brief is told which briefs and drafts its
taken briefs name changed since its last turn, and where: by numbered
decision, numbered step, or section heading, never by their text. A brief
names another by its after list, or by the name as a whole word anywhere in
its text. The first turn keeps a copy of each, under the session's id in the
working folder, and says nothing. The copies go with the session's marks.
The notice takes no lock and never holds a turn.

Needs a working folder of its own on this machine, and nothing but
`bash`, `awk`, `jq`, `git` and `flock`.
