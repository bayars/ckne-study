#!/usr/bin/env bash
# Puts the cilium CLI in ./bin (the multi-cluster lab needs it).
set -euo pipefail
cd "$(dirname "$0")/.."; mkdir -p bin; t=$(mktemp -d); trap 'rm -rf "$t"' EXIT
u=https://github.com/cilium/cilium-cli/releases/download/v0.20.3/cilium-linux-amd64.tar.gz
(cd "$t" && curl -sSfLO --retry 3 --max-time 300 "$u" && curl -sSfLO --retry 3 --max-time 60 "$u.sha256sum" && sha256sum -c cilium-linux-amd64.tar.gz.sha256sum)
tar -xzf "$t/cilium-linux-amd64.tar.gz" -C bin cilium
