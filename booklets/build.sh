#!/usr/bin/env bash
# Build the book: one HTML page, one PDF, and a PDF per chapter (PDFs need Chrome or Chromium).
cd "$(dirname "$0")" || exit 1
css=$(mktemp); trap 'rm -f "$css"' EXIT
cat > "$css" <<'CSS'
<style>
body{max-width:52rem;margin:auto;padding:1rem;font:17px/1.6 system-ui,sans-serif;color:#1a1a1a;background:#fff}
pre{background:#f4f4f4;padding:.8rem;overflow-x:auto;font-size:13.5px;line-height:1.4}
code{background:#f4f4f4;font-size:.9em}pre code{background:none}
table{border-collapse:collapse;display:block;overflow-x:auto}td,th{border:1px solid #ccc;padding:.3rem .6rem;vertical-align:top}
h1{border-bottom:2px solid #333;margin-top:3rem}
@media(prefers-color-scheme:dark){body{color:#ddd;background:#161616}pre,code{background:#242424}pre code{background:none}a{color:#8ab4f8}}
@page{size:A4;margin:16mm 14mm;@bottom-center{content:counter(page);font:9pt system-ui}}
@media print{
body{max-width:none;padding:0;font-size:10.5pt;line-height:1.45;color:#000;background:#fff}
pre,code{background:#f4f4f4;color:#000}pre code{background:none}
pre{white-space:pre-wrap;font-size:7.6pt;line-height:1.35;break-inside:avoid}
table{display:table;width:100%;font-size:9.5pt}tr{break-inside:avoid}
h1{break-before:page}h1.title{break-before:avoid}h2,h3{break-after:avoid}
header+nav+h1{break-before:page}a{color:#000;text-decoration:underline}
}
</style>
CSS
opts=(-s -f gfm -t html5 --no-highlight -H "$css")
pandoc 0[0-9]-*.md "${opts[@]}" --toc --toc-depth=2 --metadata title="CKNE Study Book" -o ../CKNE-study-book.html
echo "wrote $(cd .. && pwd)/CKNE-study-book.html"

chrome=$(command -v google-chrome || command -v chromium || command -v chromium-browser) || { echo "no Chrome/Chromium: PDFs skipped"; exit 0; }
tmp=$(mktemp -d); trap 'rm -rf "$css" "$tmp"' EXIT
pdf() { # pdf <html> <pdf>
  "$chrome" --headless=new --disable-gpu --user-data-dir="$tmp/profile" --no-pdf-header-footer --print-to-pdf="$2" "file://$1" >/dev/null 2>&1
  [ -s "$2" ] || { echo "failed: $2" >&2; exit 1; }
}
mkdir -p ../pdf
pdf "$(cd .. && pwd)/CKNE-study-book.html" "$(cd .. && pwd)/CKNE-study-book.pdf"
for f in 0[0-9]-*.md; do
  n=${f%.md}
  pandoc "$f" "${opts[@]}" --metadata pagetitle="$n" -o "$tmp/$n.html"
  pdf "$tmp/$n.html" "$(cd .. && pwd)/pdf/$n.pdf"
done
echo "wrote CKNE-study-book.pdf and pdf/*.pdf"
