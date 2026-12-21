---
enforce: [before-thinking, before-finishing]
work: [write]
summary: Guard a slip only where it is easy to make, does real harm and is hard to see; use the first guard that catches it, once, in the block that makes the behaviour.
---

# Ship checks

A guard is anything that catches a slip: a type, a lint or tooling check,
a test, a browser case, the devkit reviewer, or the operator's look at
changed screens.

## Whether a slip is owed a guard

- A slip is owed a guard only where it is easy to make, does real harm,
  and is hard to see. No guard is owed where one of the three fails, and
  a guard already there is a finding.
- The look of a shared piece or of a screen owes one guard only: the
  operator's look at changed screens. Anyone sees a wrong look at once.

## Which guard

Each slip goes to the first guard that can catch it:

1. a type, so the slip does not build;
2. a lint or tooling check, where a pattern in the code shows the slip;
3. a test, for a behaviour: a value, a rule, an answer;
4. a browser case, only where the slip shows only in a running page;
5. the devkit reviewer, for what needs judgment against the rules,
   shapes and conventions;
6. the operator's look at changed screens, for looks.

- A type, a lint or tooling check, a test or a browser case guards each
  slip with real harm, because these four run on every change. The
  reviewer and the operator's look guard only a slip whose harm comes
  slowly or shows to anyone.
- A shared piece has a gap when a place can show or forward a state
  wrongly and the code still builds. The block that makes the piece
  closes the gap with a type, so the wrong state no longer builds.
- The tests already around a gap stay until the gap closes, and the gap
  is reported. Only a bug fix writes a new test around the gap.

## Where a test sits, and what it proves

- A place is code that uses a behaviour it does not make. The piece it
  uses is a shared piece, however few places use it.
- A behaviour is tested once, by the tests of the block that makes it.
  A place does not test that behaviour again.
- A place owes tests for what it decides itself: a value it computes,
  and a rule it applies.
- A place hands values to the shared pieces it uses. It owes tests for
  three of those values only: who may act, which record, and which
  amount.
- A place also chooses which shared pieces it shows, where it shows
  them, and what else it hands them, the act included. These choices
  owe no test.
- A test checks behaviour, not how the code does it. Behaviour is
  what places and people use from the code: an answer, a refusal, a
  record, a log line or a screen.
- Code takes its shape from what its places and people need. A test
  adds nothing to that shape. The writer changes a test that needs
  more than they use. Or the writer gives the code a part that a real
  place also uses: a clock that the place passes in, for example.
- A test spells out literally each value that the outside world fixes:
  an environment key, a status code, a header, a filename another tool
  expects. That literal value is the check itself, not a bare value and
  not a second copy of a fact. A test that reads the value from the
  constant it checks proves nothing.
- A test reads the values that are yours to change, such as screen copy
  and log text, from their one home. The test checks the wiring, not
  the words.
- A test that reads the text of a stylesheet proves no look.
- One generated check opens every screen and proves that it draws. A
  new screen joins that check with no case written for it. No screen
  has its own check that it draws.

## How many tests

The writer picks the level with one question: if this is wrong, who
finds out, and what is lost? A writer who is unsure takes the higher
level.

```
+-------+---------------------------+--------------------------------+------------------+
| Level | If it is wrong            | Tests owed                     | Stop when        |
+=======+===========================+================================+==================+
| A     | harm nobody sees:         | every distinct answer;         | every answer and |
|       | data lost or leaked,      | the stranger refused: nobody   | every stranger   |
|       | rights wrong,             | signed in, the wrong role,     | has its test     |
|       | money wrong               | someone else's record;         |                  |
|       |                           | against a real database where  |                  |
|       |                           | the code touches one           |                  |
+-------+---------------------------+--------------------------------+------------------+
| B     | a user sees a wrong       | each distinct answer once,     | every answer     |
|       | result; nothing is lost   | through the module's entry     | has one test     |
|       |                           | points; an edge value counts   |                  |
|       |                           | as an answer of its own        |                  |
+-------+---------------------------+--------------------------------+------------------+
| C     | it looks wrong, anyone    | none: the operator's look      | —                |
|       | sees it at once, and the  | judges it                      |                  |
|       | fix is cheap              |                                |                  |
+-------+---------------------------+--------------------------------+------------------+
| D     | the type check or the     | none                           | —                |
|       | build catches it          |                                |                  |
+-------+---------------------------+--------------------------------+------------------+
| E     | the code breaks a written | none: the reviewer checks it.  | —                |
|       | rule, shape or convention | A harm that the break does     |                  |
|       | about where code sits or  | still owes the tests of that   |                  |
|       | what it uses              | harm's level                   |                  |
+-------+---------------------------+--------------------------------+------------------+
```

- No line of this shape lowers level A. The place that decides data,
  rights or money owes every test of level A, its security checks
  included.
- The block that makes an act decides that act. The place that hands
  the act to a shared piece does not decide it.
- A bug fix ships a test only where this shape owes one for that
  behaviour. The test fails before the fix and passes after it.
- The test of a bug fix sits in the block whose code was wrong, and
  follows the rules of its level. The test names what the code does;
  the commit tells the story of the bug.
- The test of a bug fix sits at the place that showed or forwarded a
  state wrongly, until the shared piece closes its gap.
- A surface that still changes shape ships only the tests of its main
  path, until it settles. At level A it ships every test it owes.
- A feature about several things in relation — grouped, shared,
  ordered, ranked, colliding — is tested with several of them. A test
  with only one thing passes even when the code gets the relation
  wrong.

## Guards past what is owed

- A guard that this shape does not owe is a finding, and the reviewer
  names it. The decisions of the workflow say who loosens or removes it.
- A test past the stopping point of its level is such a finding. So is
  a test that proves again what another test proves, in its own block
  or in another.
- A test is removed as proved elsewhere only after a break check:
  1. A break is made in the test's own place: in what the place decides,
     shows or forwards, never in the shared piece it uses.
  2. The break turns the other test red, or it cannot be made without a
     type or build error.
- A level A test is never removed on a type or build error alone.
