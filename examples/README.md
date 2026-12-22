# Examples

Each example pairs an `.org` file with the YAML that drives Quarto.

| File | Shows |
|:--|:--|
| `example.org` + `options.yaml` | Basic note, HTML with TOC and DOCX |
| `styling.org` + `styling.yaml` | Themes, code blocks, tables, figure sizing/options |

Run from this directory:

```bash
org2quarto example.org -c options.yaml
org2quarto styling.org -c styling.yaml
```
