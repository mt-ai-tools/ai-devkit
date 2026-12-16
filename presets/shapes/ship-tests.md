---
enforce: [before-thinking, before-finishing]
work: [write]
summary: Ship the tests a change owes with the change, once, in the block that makes the behaviour.
---

# Ship tests

- A behaviour is tested once, in the block that makes it, by that block's
  own tests. A place is code that uses a behaviour it does not make; the
  piece it uses is a shared piece, however few places use it. A place does
  not test that behaviour again.
- A place owes tests for what it decides itself: a value it computes, and
  a rule it applies.
- Of what a place hands a shared piece, it owes tests for these only: who
  may act, which record, which amount.
- Which shared pieces a place shows, where, and what else it hands them,
  the act included, is no such decision and owes no test.
- A new block ships tests for the behaviour it makes.
- A place owes no test for showing or forwarding a state of what it was
  handed (waiting, failed, refused, empty). Where a place can show or
  forward a state wrongly and still build, the shared piece has a gap. The
  block that makes the piece closes the gap, so that the wrong state no
  longer builds. Until then the tests already around the gap stay, and the
  gap is reported. No new test is written around it but a bug fix's.
- Tests assert behavior, not implementation detail.
- A test pins a value the outside world fixes — an environment key, a status
  code, a header, a filename another tool expects — by spelling it literally.
  A test that reads the constant it asserts, asserts nothing. The literal is
  neither a bare value nor a second copy of a fact; it is the assertion.
- Values that are yours to change — screen copy, log text — are read from
  their one home: the test binds the wiring, not the words.
- A test that reads a stylesheet's text proves no look. A shared piece
  promises a look: a size, a spacing, a layout at each width. That look is
  measured in a browser, on the drawn page, in the block that makes the
  piece. The operator judges a screen's own look; no test and no saved
  picture does.
- Every screen is opened by one generated check that proves it draws. A
  new screen is in that check without a case written for it. No screen has
  a check of its own that it draws.

How much is enough:

Pick the level by asking: if this is wrong, who finds out, and what is
lost? When unsure, take the higher one.

```
+-------+---------------------------+--------------------------------+------------------+
| Level | If it is wrong            | Tests owed                     | Stop when        |
+=======+===========================+================================+==================+
| A     | harm nobody sees:         | every distinct answer;         | every answer and |
|       | data lost or leaked,      | the stranger refused: nobody   | every stranger   |
|       | rights wrong,             | signed in, the wrong role,     | has its test     |
|       | money wrong               | someone else's record;         |                  |
|       |                           | where it touches the database, |                  |
|       |                           | against a real one             |                  |
+-------+---------------------------+--------------------------------+------------------+
| B     | a user sees a wrong       | each distinct answer once,     | every answer     |
|       | result; nothing is lost   | through the module's entry     | has one test     |
|       |                           | points; an edge value counts   |                  |
|       |                           | as an answer of its own        |                  |
+-------+---------------------------+--------------------------------+------------------+
| C     | it looks wrong, is seen   | a look a shared piece promises | every promised   |
|       | at once and fixed cheaply | is measured (above); a         | look is measured |
|       |                           | screen's own look owes none:   |                  |
|       |                           | the operator judges it; the    |                  |
|       |                           | check over every screen proves |                  |
|       |                           | that each screen draws         |                  |
+-------+---------------------------+--------------------------------+------------------+
| D     | the type check or the     | none                           | —                |
|       | build would catch it      |                                |                  |
+-------+---------------------------+--------------------------------+------------------+
| E     | a written rule, shape or  | none: the reviewer checks it.  | —                |
|       | convention says where     | Any harm the break does        |                  |
|       | code sits or what it      | keeps the tests of its level   |                  |
|       | uses, and the code        |                                |                  |
|       | breaks it                 |                                |                  |
+-------+---------------------------+--------------------------------+------------------+
```

- No line of this shape lowers level A. Where data, rights or money are
  decided, every security check on them included, the tests owed stand, at
  the place that decides. For an act, the block that makes it decides,
  never the place that hands it to a shared piece.
- A bug fix shows the behaviour that went wrong in a test, failing before
  the fix and passing after. The test sits in the block whose code was
  wrong, and is written as any test of its level. The test names what the
  code does; the bug's story stays in the commit. Where a place showed or
  forwarded a state wrongly, the test sits at that place until the shared
  piece's gap closes. A bug fix ships its test only where this shape owes
  one for that behaviour.
- Of the tests it owes, a surface still changing shape ships only those of
  its main path until it settles. At level A it ships all.
- A feature about several things relating — grouped, shared, ordered,
  ranked, colliding — is not proved with one of them: with one, every
  reading of the code passes.
- Tests a level does not owe, or past its stopping point, are a finding,
  and the reviewer names them. The workflow's decisions say who loosens
  or removes such a test. A test that proves again what another test
  proves, in its own block or another, is past it. A test is removed as
  proved elsewhere only on a break made in its own place. That break is in
  what the place decides, shows or forwards, never in the piece it uses.
  It must also turn the other test red, or be one that cannot be made
  without a type or build error. A level A test is never removed on a type
  or build error alone.
