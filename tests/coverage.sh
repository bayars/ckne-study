#!/usr/bin/env bash
# Every curriculum bullet must map to an existing booklet section and lab.
# COVERAGE.md rows: | bullet | booklet#Section heading | lab |
cd "$(dirname "$0")/.."
bad=0 n=0
while IFS='|' read -r _ bullet ref lab _; do
  lab=$(tr -d ' `' <<<"$lab"); ref=$(sed 's/^ *//; s/ *$//; s/`//g' <<<"$ref")
  [[ $ref == *'#'* ]] || continue
  n=$((n+1))
  [ -f "labs/$lab/check.sh" ] || { echo "no such lab for:$bullet ($lab)"; bad=1; }
  grep -qx "## ${ref#*#}" "booklets/${ref%%#*}" 2>/dev/null || { echo "no booklet section for:$bullet ($ref)"; bad=1; }
done < COVERAGE.md
[ "$n" -eq 22 ] || { echo "expected 22 curriculum bullets, found $n"; bad=1; }
for d in labs/*/*/; do d=${d#labs/}; grep -q "\`${d%/}\`" COVERAGE.md || { echo "lab not in coverage table: ${d%/}"; bad=1; }; done
[ $bad -eq 0 ] && echo "coverage: all $n bullets mapped"; exit $bad
