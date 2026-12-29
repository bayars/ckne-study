# Download charts and manifests once into .cache/, so later runs do not depend on those sites.
export CKNE_CACHE=${CKNE_CACHE:-${ROOT:-$PWD}/.cache}
# manifest <url>: print the path of a local copy.
manifest() {
  local f="$CKNE_CACHE/$(sed 's|^https://||; s|[^A-Za-z0-9._-]|_|g' <<<"$1")"
  if [ ! -s "$f" ]; then
    mkdir -p "$CKNE_CACHE"
    curl -sSfL --retry 3 --max-time 300 -o "$f.tmp" "$1" && mv "$f.tmp" "$f" || { echo "download failed: $1" >&2; rm -f "$f.tmp"; return 1; }
  fi
  echo "$f"
}
# chart <repo> <name> <version>: print the path of a local chart archive.
chart() {
  local dir="$CKNE_CACHE/charts" f; f="$dir/$2-$3.tgz"
  if [ ! -s "$f" ]; then
    mkdir -p "$dir"
    local i; for i in 1 2 3; do helm pull "$2" --repo "$1" --version "$3" -d "$dir" >&2 && break; sleep 10; done
    [ -s "$f" ] || { echo "download failed: chart $2 $3" >&2; return 1; }
  fi
  echo "$f"
}
export -f manifest chart
