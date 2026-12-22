# org2quarto

Render Emacs Org files through [Quarto](https://quarto.org) using a YAML config file.

Converts `.org` → Markdown with Pandoc, prepends your YAML as Quarto frontmatter,
and renders to any Quarto output format (html, pdf, docx, typst, revealjs, epub, ...).

## Requirements

- [Quarto CLI](https://quarto.org/docs/get-started/installation.html) (its bundled Pandoc is used)
- bash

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

The YAML contents are prepended verbatim, so anything Quarto supports works:
`format`, `execute`, `toc`, `code-fold`, per-format blocks, `filters`, custom
formats from extensions, and so on. Org `TITLE`/`AUTHOR`/`DATE` are added only
when the YAML does not define them.

Rendering happens in the Org file's directory, so relative images and links resolve.
It writes `<name>.qmd` and refuses to overwrite an existing one.

## Example

```bash
cd examples
org2quarto example.org -c options.yaml
org2quarto styling.org -c styling.yaml
```

See [OPTIONS.md](OPTIONS.md) for code-block, theme, table, and figure/image
sizing options (each key marked tested or doc-only), and
[examples/README.md](examples/README.md) for what each example covers.

## Notes from testing

- Org `#+NAME` labels drive Quarto cross-references; use `tbl-...` / `fig-...`
  prefixes (`tbl:a` exports as `{#tbl:a}` and does not become a float).
- `#+ATTR_HTML: :width ...` is the reliable way to size embedded images; it
  carries through to both HTML and DOCX.

## License

MIT
