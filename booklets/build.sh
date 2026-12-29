#!/usr/bin/env bash
# Markdown to PDF: the whole book and one PDF per chapter.  ./booklets/build.sh
# Needs pandoc 3.1.7+ and typst, in bin/ or on PATH.
cd "$(dirname "$0")" || exit 1
PATH="$(cd .. && pwd)/bin:$PATH"
command -v typst >/dev/null || { echo "typst not found (see README)"; exit 1; }
opts=(-f gfm --pdf-engine=typst -H book.typ -B before.typ --metadata-file=meta.yaml -V papersize=a4 -V mainfont="Libertinus Serif" -V fontsize=11pt -V page-numbering=1)
mkdir -p ../pdf
pandoc 0[0-9]-*.md "${opts[@]}" --toc --toc-depth=2 -V title="Study Book for the CKNE Exam" -V subtitle="Unofficial preparation for Certified Kubernetes Network Engineer" -o ../CKNE-study-book.pdf || exit 1
for f in 0[0-9]-*.md; do pandoc "$f" "${opts[@]}" -o "../pdf/${f%.md}.pdf" || exit 1; done
echo "wrote CKNE-study-book.pdf and pdf/*.pdf"
