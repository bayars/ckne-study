#!/usr/bin/env bash
# Proves a lab: check fails before the solution, passes after it, fails again after reset.
cd "$(dirname "$0")/.."; lab=$1; log=.superpowers/logs/${lab//\//_}.log; mkdir -p .superpowers/logs; : >"$log"
step() { echo "== $*" >>"$log"; ./lab.sh "$@" >>"$log" 2>&1; }
die() { echo "$lab: $1 (log: $log)"; tail -25 "$log"; exit 1; }
step up "$lab" || die "up failed"
step check "$lab" && die "check passed BEFORE solution"
grep -q '  FAIL' "$log" || die "check errored without a FAIL line"
step solve "$lab" || die "solution failed"
step check "$lab" || die "check failed after solution"
step reset "$lab" || die "reset failed"
step up "$lab" || die "second up failed"
step check "$lab" && die "check passed after reset"
step reset "$lab"
echo "$lab: OK"
