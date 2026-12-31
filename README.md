# org2quarto

Render Emacs Org files through [Quarto](https://quarto.org) using a YAML config file.

Converts `.org` → Markdown with Pandoc, prepends your YAML as Quarto frontmatter,
and renders to any Quarto output format (html, pdf, docx, typst, revealjs, epub, ...).

## Requirements

- [Quarto CLI](https://quarto.org/docs/get-started/installation.html) and Pandoc,
  found on `PATH` (override with the `QUARTO` / `PANDOC` environment variables).
  When `pandoc` is not on `PATH`, `org2quarto` falls back to the Pandoc bundled
  with Quarto (`<quarto-bin>/tools/<arch>/pandoc`).
- bash (works with macOS bash 3.2; no GNU `readlink -f` needed)

## Usage

```bash
org2quarto note.org                       # defaults to format: html
org2quarto note.org -c options.yaml        # all Quarto options from YAML
org2quarto note.org -c options.yaml -t docx
org2quarto note.org -o report.docx -t docx
org2quarto note.org -k                    # keep the intermediate .qmd
org2quarto note.org -e quarto-ext/fontawesome   # install & use an extension
org2quarto note.org -x _extensions        # use an existing extensions dir
```

### Options

- `-c, --config FILE` — YAML file with Quarto frontmatter/options (the single source of config)
- `-t, --to FORMAT` — output format (overrides the YAML `format:` key)
- `-o, --output FILE` — output filename
- `-k, --keep` — keep the generated `.qmd`
- `-e, --extension NAME` — install a Quarto extension first (repeatable)
- `-x, --extensions-dir DIR` — use an existing `_extensions` directory
  (symlinked as `_extensions` next to the Org file if it lives elsewhere)

The YAML contents are prepended verbatim, so anything Quarto supports works:
`format`, `execute`, `toc`, `code-fold`, per-format blocks, `filters`, custom
formats from extensions, and so on. Org `TITLE`/`SUBTITLE`/`AUTHOR`/`DATE` are
added only when the YAML does not define those keys at the top level.

Rendering happens in the Org file's directory, so relative images and links resolve.
It writes `<name>.qmd` and refuses to overwrite an existing one.
`-e` and `-x` cannot be combined. With `-x`, an existing `_extensions` directory
or symlink is preserved if it points to the requested directory; a conflicting path
is an error. A symlink created by the script is removed after success or failure.

Org `#+DATE:` timestamps such as `<2024-01-01 Mon>` are copied unchanged into
frontmatter; `org2quarto` does not convert them to Quarto dates.

## Example

```bash
cd examples
org2quarto example.org -c options.yaml
org2quarto styling.org -c styling.yaml
org2quarto example.org -c quarto-pdf.yaml   # Typst PDF with pdf-layout.typ theme
```

## org2pdf (no Quarto)

`org2pdf` exports Org straight to PDF with Pandoc + Typst (no LaTeX), using the
same `pdf-layout.typ` theme. Typst comes from `$TYPST`, `PATH`, or Quarto's bundled copy.
An explicit `#+DATE:` (including an empty one) is preserved; today's date is
used only when the directive is absent. With the default Typst engine, images must
stay within the Org file's directory (or its subdirectories). Typst's project root
is that directory, so links such as `../images/plot.png` are not accessible.

```bash
org2pdf note.org                    # writes note.pdf next to note.org
org2pdf note.org -o out/report.pdf
org2pdf note.org -e xelatex         # another pandoc --pdf-engine
org2pdf note.org -- --toc           # extra args passed to pandoc
```

## Supporting files

- `figure-width.lua` — Pandoc filter (applied automatically) that moves Org
  `#+ATTR_HTML: :width` from the figure onto the image, so widths survive in Typst output.
- `pdf-layout.typ` — shared Typst theme (fonts, headings, tables, code, page footer).
  When Charter/Helvetica Neue/Menlo are not installed, Typst prints "unknown font
  family" warnings and falls back to its bundled fonts; the output is unaffected.

Keep each helper next to its real script (`figure-width.lua` with `org2quarto`,
`pdf-layout.typ` with `org2pdf`). Both scripts support installation through symlinks.

Run shell tests with either `/bin/bash tests/smoke.sh` or `bash tests/smoke.sh`;
the main smoke runner also invokes the PDF regression suite. The PDF suite can
also run directly with `/bin/bash tests/pdf-smoke.sh` or `bash tests/pdf-smoke.sh`
and requires Pandoc (it uses a controlled PDF engine).

See [OPTIONS.md](OPTIONS.md) for code-block, theme, table, and figure/image
sizing options (each key marked tested or doc-only), and
[examples/README.md](examples/README.md) for what each example covers.

## Notes from testing

- Org `#+NAME` labels drive Quarto cross-references; use `tbl-...` / `fig-...`
  prefixes (`tbl:a` exports as `{#tbl:a}` and does not become a float).
- `#+ATTR_HTML: :width ...` is the reliable way to size embedded images; it
  carries through to HTML, DOCX, and (via `figure-width.lua`) Typst/PDF.
- `#+DATE: \today` is rendered as Quarto's `today`.

## License

MIT
