#!/usr/bin/env bash
# Tests for the lab runner and assert library. No cluster needed.
cd "$(dirname "$0")/.."
pass=0 fail=0
t() { local d=$1; shift; if "$@" >/dev/null 2>&1; then pass=$((pass+1)); else fail=$((fail+1)); echo "FAIL: $d"; fi; }
tmp=$(mktemp -d); trap 'rm -rf "$tmp" labs/zz-test mocks/zz-mock' EXIT
for n in 01-dummy 02-dummy; do mkdir -p labs/zz-test/$n; printf 'PROFILE=cilium\nNEED_MB=3000\nMINUTES=5\n' > labs/zz-test/$n/lab.env; done
list_has_all() { local out; out=$(./lab.sh list); for f in $(find labs mocks -name lab.env 2>/dev/null); do local ld; ld=$(dirname "$f"); echo "$out" | grep -q "${ld#labs/}" || return 1; done; }
rc() { local want=$1; shift; "$@" >"$tmp/out" 2>&1; [ $? -eq "$want" ]; }
t "list prints every lab" list_has_all
t "unknown lab exits 2" rc 2 ./lab.sh up no-such-lab
t "ambiguous name exits 2" rc 2 env CKNE_AVAIL_MB=100 CKNE_STATE="$tmp/state" ./lab.sh up dummy
t "low memory exits 3" rc 3 env CKNE_AVAIL_MB=100 CKNE_STATE="$tmp/state" ./lab.sh up zz-test/01-dummy
t "low memory message says need" grep -q need "$tmp/out"
asrt() { RETRY=1 bash -c "source lib/assert.sh; $1"; }
t "expect_fail counts success as failure" rc 1 asrt 'expect_fail x true; finish'
t "expect_ok counts failure" rc 1 asrt 'expect_ok x false; finish'
t "finish passes when all pass" rc 0 asrt 'expect_ok x true; expect_fail y false; finish'
t "finish with no assertions fails" rc 1 asrt 'finish'
t "failure is sticky" rc 1 asrt 'expect_ok a false; expect_ok b true; finish'
# stubbed cluster tools: exercise 'up' without touching docker or a real cluster
mkdir -p "$tmp/stub" "$tmp/st"; printf '#!/bin/sh\necho ckne\n' > "$tmp/stub/kind"; printf '#!/bin/sh\nexit 0\n' > "$tmp/stub/docker"; cp "$tmp/stub/docker" "$tmp/stub/kubectl"; chmod +x "$tmp"/stub/*
echo cilium > "$tmp/st/profile"
up() { env PATH="$tmp/stub:$PATH" CKNE_STATE="$tmp/st" ./lab.sh up zz-test/01-dummy; }
echo task > labs/zz-test/01-dummy/task.md
echo '[ -n "$CERT_MANAGER_VERSION" ] && [ -n "$CILIUM_VERSION" ]' > labs/zz-test/01-dummy/setup.sh
t "lab scripts see pinned versions" up
printf 'false\ntrue\n' > labs/zz-test/01-dummy/setup.sh
t "failing setup step fails up" rc 1 up
# weighted mock scoring: a task counts only if all its assertions pass; pass mark 67
t "70 of 100 points passes" rc 0 asrt 'task 70 a; expect_ok x true; task 30 b; expect_ok y true; expect_ok z false; finish'
t "weighted score is printed" grep -q "70/100" "$tmp/out"
t "60 of 100 points fails" rc 1 asrt 'task 60 a; expect_ok x true; task 40 b; expect_ok y false; finish'
# a mock must never leave its cluster behind for the next lab
printf '#!/bin/sh\n[ "$1 $2" = "get clusters" ] && { echo ckne; exit 0; }\necho "$@" >> "%s"\n' "$tmp/kind.log" > "$tmp/stub/kind"
mkdir -p mocks/zz-mock; printf 'PROFILE=cilium\nFRESH=1\nNEED_MB=10\nMINUTES=1\n' > mocks/zz-mock/lab.env
echo cilium > "$tmp/st/profile"; echo mocks/zz-mock > "$tmp/st/active"
env PATH="$tmp/stub:$PATH" CKNE_STATE="$tmp/st" ./lab.sh reset zz-mock >/dev/null 2>&1
t "resetting a mock deletes its cluster" grep -q "delete cluster --name ckne" "$tmp/kind.log"
rm -rf mocks/zz-mock
# only the runner's own cluster names may ever be deleted
printf '#!/bin/sh\n[ "$1 $2" = "get clusters" ] && { printf "ckne\\nckne-mine\\n"; exit 0; }\necho "$@" >> "%s"\n' "$tmp/kind2.log" > "$tmp/stub/kind"
env PATH="$tmp/stub:$PATH" CKNE_STATE="$tmp/st" ./lab.sh down >/dev/null 2>&1
t "down deletes ckne" grep -q "delete cluster --name ckne " "$tmp/kind2.log"
t "down leaves a user cluster alone" bash -c "! grep -q ckne-mine '$tmp/kind2.log'"
# starting a lab after a mock must delete the old cluster BEFORE creating the new one
printf '#!/bin/sh\ncase "$1 $2" in\n "get clusters") [ -f %s ] && echo ckne ;;\n "delete cluster") rm -f %s; echo delete >> %s ;;\n "create cluster") touch %s; echo create >> %s ;;\nesac\nexit 0\n' "$tmp/up" "$tmp/up" "$tmp/order" "$tmp/up" "$tmp/order" > "$tmp/stub/kind"
cp "$tmp/stub/docker" "$tmp/stub/helm"; touch "$tmp/up"
echo cilium > "$tmp/st/profile"; echo mocks/mock-1 > "$tmp/st/active"
echo true > labs/zz-test/01-dummy/setup.sh
env PATH="$tmp/stub:$PATH" CKNE_STATE="$tmp/st" CKNE_AVAIL_MB=99999 ./lab.sh up zz-test/01-dummy >/dev/null 2>&1
t "after a mock: delete, then create" test "$(tr '\n' ' ' < "$tmp/order")" = "delete create "
# transient download errors are retried
printf '#!/bin/sh\necho x >> %s\n[ $(wc -l < %s) -ge 3 ]\n' "$tmp/n" "$tmp/n" > "$tmp/stub/flaky"; chmod +x "$tmp/stub/flaky"
t "retry succeeds on third attempt" env RETRY_DELAY=0 bash -c "source lib/cluster.sh; retry '$tmp/stub/flaky'"
t "retry gives up" rc 1 env RETRY_DELAY=0 bash -c "source lib/cluster.sh; retry false"
# charts and manifests are downloaded once, then reused
mkdir -p "$tmp/dl"; printf '#!/bin/sh\necho x >> %s\nwhile [ $# -gt 0 ]; do [ "$1" = -o ] && { echo data > "$2"; }; shift; done\n' "$tmp/curls" > "$tmp/dl/curl"; chmod +x "$tmp/dl/curl"
m() { env PATH="$tmp/dl:$PATH" CKNE_CACHE="$tmp/cache" bash -c 'source lib/cache.sh; manifest https://example.test/a/v1/x.yaml'; }
t "manifest returns a local file" test "$(cat "$(m)")" = data
m >/dev/null; t "manifest downloads once" test "$(wc -l < "$tmp/curls")" -eq 1
t "helpers reach child scripts" env CKNE_CACHE="$tmp/cache" bash -c 'source lib/cache.sh; bash -c "type chart manifest >/dev/null"'
# every lab explains its solution, and solve prints it (run from a copy, so no real cluster is reachable)
explained() { local e d bad=0; for e in labs/*/*/lab.env mocks/*/lab.env; do d=${e%/lab.env}; case $d in */zz-*) continue;; esac
  grep -q '^\*\*Change' "$d/explain.md" 2>/dev/null && grep -q '^\*\*Why' "$d/explain.md" && grep -q '^\*\*Avoid' "$d/explain.md" || { echo "no explanation: $d"; bad=1; }; done; return $bad; }
t "every lab has change, why and prevention notes" explained
copy="$tmp/copy"; mkdir -p "$copy/labs/core" "$tmp/noop" "$copy/state"; cp -r lab.sh lib versions.env "$copy/"; cp -r labs/core/04-pod-connectivity "$copy/labs/core/"
printf '#!/bin/sh\nexit 0\n' > "$tmp/noop/kubectl"; chmod +x "$tmp/noop/kubectl"; echo core/04-pod-connectivity > "$copy/state/active"
lab() { env PATH="$tmp/noop:$PATH" CKNE_STATE="$copy/state" bash "$copy/lab.sh" "$@"; }
t "solve prints the explanation" bash -c "$(declare -f lab); tmp='$tmp' copy='$copy'; lab solve core/04 | grep -q '^\*\*Why'"
t "explain prints it without applying anything" bash -c "$(declare -f lab); tmp='$tmp' copy='$copy'; rm '$copy/state/active'; lab explain core/04 | grep -q '^\*\*Why'"
echo "runner tests: $pass passed, $fail failed"; [ $fail -eq 0 ]
