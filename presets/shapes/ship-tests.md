---
enforce: [before-finishing]
work: [write]
summary: Ship the tests with the change, not after it.
---

# Ship tests

- A bug fix in executable code ships a test that fails before and passes after.
- A new executable module ships tests for its observable behavior.
- Tests assert behavior, not implementation detail.
- A test pins a value the outside world fixes — an environment key, a status
  code, a header, a filename another tool expects — by spelling it literally.
  A test that reads the constant it asserts, asserts nothing. The literal is
  neither a bare value nor a second copy of a fact; it is the assertion.
- Values that are yours to change — screen copy, log text — are read from
  their one home: the test binds the wiring, not the words.
- A test that reads a stylesheet's text proves no look. A visual change is
  measured in a browser, on the drawn page.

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
| C     | it looks wrong, is seen   | the screen renders, and        | those two pass   |
|       | at once and fixed cheaply | its main action works          |                  |
+-------+---------------------------+--------------------------------+------------------+
| D     | the type check or the     | none                           | —                |
|       | build would catch it      |                                |                  |
+-------+---------------------------+--------------------------------+------------------+
```

- A bug fix shows the behaviour that went wrong in a test, written as any
  test of its level, failing before the fix and passing after. The test
  names what the code does; the bug's story stays in the commit.
- A surface still changing shape is level C until it settles.
- A feature about several things relating — grouped, shared, ordered,
  ranked, colliding — is not proved with one of them: with one, every
  reading of the code passes.
- Tests past a level's stopping point are a finding: the reviewer names
  them, and the operator decides whether they are loosened or removed.
