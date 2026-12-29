// Look of the PDF book. Included by build.sh into pandoc's Typst template.
#set text(hyphenate: false)
#set par(justify: false, leading: 0.68em, spacing: 1.1em)
#show heading: set text(font: "Lato", fill: rgb("#12355b"))
#show heading: set block(above: 1.5em, below: 0.8em)
#show heading.where(level: 1): it => {
  pagebreak(weak: true)
  block(below: 1.4em, width: 100%, inset: (bottom: 8pt), stroke: (bottom: 1.5pt + rgb("#12355b")), text(size: 20pt, it.body))
}
#show heading.where(level: 2): set text(size: 14pt)
#show heading.where(level: 3): set text(size: 11.5pt)
#show raw: set text(font: ("Hack", "DejaVu Sans Mono"))
#show raw.where(block: true): it => block(width: 100%, fill: rgb("#f5f7f9"), stroke: (left: 2pt + rgb("#9db4cc")), inset: 8pt, radius: 2pt, text(size: 7.6pt, it))
#show raw.where(block: false): set text(size: 1.05em, fill: rgb("#7a2048"))
#set table(inset: 6pt, stroke: (x, y) => (bottom: 0.5pt + rgb("#c5ced8"), top: if y == 0 { 1pt + rgb("#12355b") }), fill: (x, y) => if y == 0 { rgb("#e8eef5") })
#show table: set text(size: 9.5pt)
#show figure: set block(breakable: true)
#show link: set text(fill: rgb("#1a5fb4"))
#show table.cell: set align(left)
