// Shared Typst theme for org2pdf (pandoc) and org2quarto (Quarto).
// Fonts fall back to Typst's bundled Libertinus / DejaVu when the macOS
// fonts (Charter, Helvetica Neue, Menlo) are not installed.

#let accent = rgb("#1f4e79")
#let muted = rgb("#5f6b7a")
#let rule = rgb("#c9d3df")
#let shade = rgb("#f3f6fa")

#set text(font: ("Charter", "Libertinus Serif"), size: 10pt)
#set par(justify: true, leading: 0.68em)

// Headings: sans-serif, accent colour, rule under top-level sections.
#show heading: set text(font: ("Helvetica Neue", "Helvetica", "Libertinus Serif"), fill: accent)
#show heading: set block(above: 1.4em, below: 0.7em)
#show heading.where(level: 1): it => block(width: 100%, stroke: (bottom: 0.6pt + rule), inset: (bottom: 0.3em), it)

// Links and code.
#show link: set text(fill: accent)
#show raw: set text(font: ("Menlo", "DejaVu Sans Mono"))
#show raw.where(block: true): it => block(
  width: 100%, fill: shade, stroke: 0.5pt + rule, radius: 3pt, inset: 8pt, it,
)

// Tables: light rules and a shaded header row.
#set table(
  stroke: (_, y) => (bottom: 0.5pt + rule, top: if y == 0 { 0.8pt + accent } else { none }),
  fill: (_, y) => if y == 0 { shade },
)
#show table.cell.where(y: 0): set text(weight: "bold")

// Running footer with page numbers.
#set page(footer: context [
  #set text(size: 8pt, fill: muted)
  #h(1fr) #counter(page).display("1 / 1", both: true)
])

// Draw unchecked task boxes without relying on a font's symbol glyph.
#show "☐": [#box(width: 0.7em, height: 0.7em, stroke: 0.6pt)#h(0.2em)]

// Keep inline code inside table cells; never alter executable code blocks.
#show table.cell: cell => {
  show raw.where(block: false): code => text(
    font: ("Menlo", "DejaVu Sans Mono"),
    size: 0.8em,
    hyphenate: false,
    code.text.replace(regex("[./_-]"), match => match.text + "\u{200b}"),
  )
  cell
}
