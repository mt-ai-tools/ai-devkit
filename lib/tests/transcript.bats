bats_require_minimum_version 1.5.0

# Behavior tests for the transcript reader: the last reply's size comes back,
# read from the whole where the end holds no reply, and a transcript that
# cannot be read is refused rather than read as a context still short.

setup() {
  transcript="$BATS_TEST_TMPDIR/transcript.jsonl"
  : >"$transcript"
  fakebin="$BATS_TEST_TMPDIR/fakebin"
  mkdir "$fakebin"
}

# One reply of the main conversation, carrying a context of the size given.
reply() {
  printf '{"type":"assistant","message":{"usage":{"input_tokens":%s}}}\n' "$1" >>"$transcript"
}

# A line after the last reply longer than the end read first, so the end
# holds no reply.
long_line() {
  printf '{"type":"user","message":"%s"}\n' "$(printf 'x%.0s' {1..100})" >>"$transcript"
}

# The size read with the end read first cut to the bytes given, in a shell a
# failure does not stop, with the stand-ins in the fake bin first on the path.
size_read() {
  # shellcheck disable=SC2016 # The bash handed the script expands it, with the arguments after it.
  run --separate-stderr env PATH="$fakebin:$PATH" bash -c \
    '. "$1"; TRANSCRIPT_TAIL_BYTES="$2"; last_reply_size "$3" false' \
    _ "$BATS_TEST_DIRNAME/../readers/transcript.sh" "$1" "$transcript"
}

@test "the last reply's size comes back, read from the whole where the end holds none" {
  reply 100
  reply 200
  long_line
  size_read 50
  [ "$status" -eq 0 ]
  [ "$output" = 200 ]
}

# regression: an end that could not be read was taken as one holding no reply, and the size came back empty, as a context still short.
@test "an end that cannot be read is refused" {
  reply 100
  real_tail="$(command -v tail)"
  # shellcheck disable=SC2016 # The stand-in's own bash expands its arguments.
  printf '#!/usr/bin/env bash\n[ "$1" != -c ] || exit 2\nexec %q "$@"\n' "$real_tail" >"$fakebin/tail"
  chmod +x "$fakebin/tail"
  size_read 1000
  [ "$status" -ne 0 ]
  [ -z "$output" ]
}

# regression: a transcript whose length could not be read was taken as no longer than its end, and the size came back empty.
@test "a transcript whose length cannot be read is refused" {
  reply 100
  long_line
  printf '#!/usr/bin/env bash\nexit 2\n' >"$fakebin/wc"
  chmod +x "$fakebin/wc"
  size_read 50
  [ "$status" -ne 0 ]
  [ -z "$output" ]
}

# regression: a whole transcript that could not be read gave no size, and the size came back empty.
@test "a whole transcript that cannot be read is refused" {
  reply 100
  long_line
  # A jq that reads the end and fails on the next read, the whole one.
  real_jq="$(command -v jq)"
  printf '#!/usr/bin/env bash\n[ ! -e %q ] || exit 2\n: >%q\nexec %q "$@"\n' \
    "$BATS_TEST_TMPDIR/jq-ran" "$BATS_TEST_TMPDIR/jq-ran" "$real_jq" >"$fakebin/jq"
  chmod +x "$fakebin/jq"
  size_read 50
  [ "$status" -ne 0 ]
  [ -z "$output" ]
}
