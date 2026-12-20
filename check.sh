#!/usr/bin/env bash
# The gate: total functions only (Gate.lean: no partial/unsafe/extern/implemented_by, no panicking access, no while/repeat, no sorry),
# both builds (stock Lean and Leaner), the unit tests, and the differential tests against the real sqlite3.
set -uo pipefail
cd "$(dirname "$0")" || exit 1
mkdir -p .lake
fail=0
lake build lsqlite3 Tests LSqlProofs >/dev/null 2>.lake/check-build.log || { tail -20 .lake/check-build.log; echo "check: stock build (or a #guard, or a proof) failed" >&2; exit 1; }
# (pipefail: a failing diff.sh fails the pipeline, so the gate)
# the compiled environment's view (Gate.lean): one line per finding
lake build gate >/dev/null 2>.lake/gate-build.log || { tail -20 .lake/gate-build.log; echo "check: gate build failed" >&2; exit 1; }
lake exe gate || { echo "check: totality gate failed" >&2; fail=1; }
tests/diff.sh .lake/build/bin/lsqlite3 | tail -1 || fail=1
tests/diff.sh --file .lake/build/bin/lsqlite3 | tail -1 || fail=1
tests/compat.sh .lake/build/bin/lsqlite3 || fail=1
if [ -z "${H:-}" ]; then
  echo "check: H (a Leaner checkout) is unset: skipping the Leaner build and its differential tests"
elif [ -x leaner/.lake/build/bin/lsqlite3 ] || [ "${LEANER_BUILD_CHECK:-1}" = 1 ]; then
  (cd leaner && nix develop "$H" -c lake -Kleaner="$H" build >../.lake/leaner-build.log 2>&1) \
    || { tail -20 .lake/leaner-build.log; echo "check: leaner build failed" >&2; exit 1; }
  tests/diff.sh leaner/.lake/build/bin/lsqlite3 | tail -1 || fail=1
  tests/diff.sh --file leaner/.lake/build/bin/lsqlite3 | tail -1 || fail=1
  tests/compat.sh leaner/.lake/build/bin/lsqlite3 || fail=1
fi
[ $fail = 0 ] && echo "check: ok"
exit $fail
