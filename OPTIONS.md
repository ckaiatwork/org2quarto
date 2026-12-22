# Options reference

How Org source maps to Quarto output, and which YAML keys control it.
Everything marked **[tested]** was rendered in this container with Quarto
1.8.27 and the output inspected. Keys marked **[doc]** come from Quarto's
schema (`quarto.org/docs/reference`) but were not re-verified per format.

## Conversion path

`org2quarto` converts with the Quarto-bundled Pandoc: `-f org -t markdown`,
then prepends your YAML as frontmatter. That matters for styling:

- Org **tables** become Pandoc pipe tables.
- Org **special blocks** (`#+BEGIN_callout-note`) become fenced divs.
- Org **source blocks** become fenced code blocks with the language.
- `#+CAPTION` / `#+NAME` on tables and images become captions and labels.
- `#+ATTR_HTML` / `#+ATTR_LATEX` on images become Pandoc attributes.

**Floats:** Quarto numbers a table or figure only when it has a label
(`#+NAME: tbl-...` / `#+NAME: fig-...`). **[tested]** a captioned but unnamed
table exports as `: My caption` and renders as *plain text* under the table;
with a NAME it renders as `Table 1: My caption` and is cross-referenceable.

## Code blocks

```yaml
format:
  html:
    code-block-bg: true
    code-block-border-left: "#31BAE9"
    code-copy: true
    highlight-style: dracula
    code-tools: true
    code-fold: true
    code-line-numbers: true
```

| Key | What it does | Formats |
|:--|:--|:--|
| `code-block-bg` | background color on code blocks (true or hex) **[tested]** | html, pdf |
| `code-block-border-left` | thick left border (true or hex) **[tested]** | html, pdf |
| `code-copy` | copy button (`true`/`false`/`hover`) **[tested]** | html |
| `highlight-style` | syntax theme: a11y arrow atom-one ayu ayu-mirage breeze breezedark dracula espresso github gruvbox haddock kate monochrome monokai none nord oblivion printing pygments radical solarized tango vim-dark zenburn **[tested html]** | html, docx, ms, pdf |
| `code-tools` | menu to hide/show code **[tested]** | html |
| `code-fold` | collapsible code **[doc]** | html |
| `code-line-numbers` | line numbers **[doc]** | html, pdf |
| `code-overflow` | `wrap` or `scroll` for long lines **[doc]** | html |

`monofont` sets the code font (html, pdf, context) **[doc]**.

## Themes

```yaml
format:
  html:
    theme: [minty, custom.scss]
    css: extra.css
```

- `theme` **[tested]** accepts a bundled theme name, a `.scss` file, a list of
  both, or a `{light: ..., dark: ...}` pair. Bundled Bootstrap themes in
  1.8.27: cerulean cosmo cyborg darkly flatly journal litera lumen lux materia
  minty morph pulse quartz sandstone simplex sketchy slate solar spacelab
  superhero united vapor yeti zephyr. Other formats: `theme: null` for
  plain, or `colortheme`/`fonttheme`/`innertheme` for PDF/beamer.
- Custom `.scss` files must contain at least one layer boundary, e.g.
  `/*-- scss:defaults --*/` or `/*-- scss:rules --*/`; Quarto errors otherwise
  **[tested]**.
- `css` **[tested]** adds plain stylesheets on top of the theme.
- `minimal: true` disables built-in html theming **[doc]**.

## Tables

```yaml
format:
  html:
    tbl-cap-location: bottom   # top (default), bottom, margin
```

| Key | What it does | Formats |
|:--|:--|:--|
| `tbl-cap-location` | caption position **[tested]** | html, pdf |
| `tbl-colwidths` | explicit column widths **[doc]** | html, pdf, docx |
| `tbl-cap` / `tbl-subcap` | caption/subcaption per table **[doc]** | all |

Org-side: `#+NAME` is the label (use `tbl-` prefix, not `tbl:`), `#+CAPTION`
the caption. `#+ATTR_HTML: :align lrc` etc. passes attributes to Pandoc.

## Figures and embedded images

Image sizing from Org:

```org
#+NAME: fig-red
#+CAPTION: A red square
#+ATTR_HTML: :width 200px
[[./red.png]]
```

- `#+ATTR_HTML: :width 200px` **[tested]** emits `<figure ... width="200px">`
  in HTML.
- `#+ATTR_HTML: :width 2in` on an unnamed image **[tested]** becomes
  `![](img){width="2in"}` in Markdown and a 2-inch image in DOCX
  (`wp:extent cx="1828800"` EMUs = 2 in).
- With `#+NAME` present, Pandoc emits an HTML `<figure>`; DOCX gets the
  caption but sizing is only guaranteed via the unnamed-image form above
  **[tested]**.
- `#+ATTR_LATEX: :width 2in` is dropped by the Markdown conversion
  **[tested]**; use `#+ATTR_HTML` for both HTML and DOCX.

```yaml
format:
  html:
    fig-cap-location: bottom   # top, bottom (default), margin
    fig-responsive: true       # responsive images [tested default true]
    fig-alt: "red square"      # alt text [tested]
  docx:
    fig-align: center          # default, left, right, center [tested]
```

| Key | What it does | Formats |
|:--|:--|:--|
| `fig-cap-location` | caption position **[tested]** | html, pdf |
| `fig-responsive` | responsive images **[tested]** | html |
| `fig-alt` | alt text **[tested]** | html |
| `fig-align` | alignment **[tested]** | docx, pdf, html |
| `fig-width` / `fig-height` | defaults for *computed* figures (Jupyter/R) **[doc]** | all |
| `fig-dpi`, `fig-format` | computed figure DPI/format **[doc]** | all |

## Docx specifics

```yaml
format:
  docx:
    highlight-style: github
    reference-doc: template.docx
```

- `reference-doc` **[doc]** reuses a Word template for styles.
- `highlight-style` **[tested]** works for docx too.
- Captions from named Org tables/images appear as Word captions **[tested]**.

## PDF specifics

- Requires a LaTeX engine on the machine (none installed in this container);
  `documentclass`, `pdf-engine`, `pdf-engine-opt`, `geometry`, `mainfont` etc.
  are passed straight through **[doc]**.
