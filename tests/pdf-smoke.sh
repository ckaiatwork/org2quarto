#!/usr/bin/env bash
# Real Pandoc conversion with a controlled Typst compiler that captures its input.
set -euo pipefail
repo=$(cd "$(dirname "$0")/.." && pwd -P)
command -v pandoc >/dev/null || { echo 'pandoc required for smoke tests' >&2; exit 1; }
tmp=$(mktemp -d "${TMPDIR:-/tmp}/org2pdf-smoke.XXXXXX")
trap 'rm -rf "$tmp"' EXIT
fail() { echo "FAIL: $*" >&2; exit 1; }
pass() { echo "ok - $* ($BASH_VERSION)"; }
contains() { grep -Fqx -- "$2" "$1" || fail "$1 missing: $2"; }
[[ -x "$repo/org2pdf" ]] || fail 'org2pdf is not executable'
run_pdf() { "$BASH" "$repo/org2pdf" "$tmp/input.org" "$@"; }
expect_error() {
    local diagnostic=$1
    shift
    if "$@" > "$tmp/stdout" 2> "$tmp/stderr"; then fail "expected error: $diagnostic"; fi
    grep -Fq -- "$diagnostic" "$tmp/stderr" || fail "missing diagnostic: $diagnostic"
}

mkdir -p "$tmp/bin" "$tmp/chain"
cat > "$tmp/bin/typst" <<'ENGINE'
#!/bin/sh
set -eu
[ "$1" = compile ] || exit 21
[ "$2" = --root ] || exit 22
[ "$3" = "$(pwd -P)" ] || exit 23
cp "$4" "$ORG2PDF_CAPTURE"
printf 'controlled PDF\n' > "$5"
ENGINE
chmod +x "$tmp/bin/typst"
PANDOC=$(command -v pandoc)
export TYPST="$tmp/bin/typst" ORG2PDF_CAPTURE="$tmp/captured.typ" PANDOC
printf '#+TITLE: smoke\n#+DATE: 1999-02-03\n* Heading\n' > "$tmp/input.org"

"$BASH" "$repo/org2pdf" --help >/dev/null
pass 'PDF help'
run_pdf -o "$tmp/preserved.pdf"
contains "$tmp/captured.typ" '  date: [1999-02-03],'
[[ -s "$tmp/preserved.pdf" ]] || fail 'PDF engine not called'
pass 'explicit date preserved'

printf '#+TITLE: smoke\n#+dAtE:   1999-04-05\n* Heading\n' > "$tmp/input.org"
run_pdf -o "$tmp/mixed-case.pdf"
contains "$tmp/captured.typ" '  date: [1999-04-05],'
pass 'mixed-case Org date preserved'

printf '#+TITLE: smoke\n#+DATE:\n* Heading\n' > "$tmp/input.org"
run_pdf -o "$tmp/empty.pdf"
if grep -q '^  date: \[' "$tmp/captured.typ"; then fail 'empty date replaced'; fi
pass 'empty date preserved'

printf '#+TITLE: smoke\n* Heading\n' > "$tmp/input.org"
run_pdf -o "$tmp/default.pdf"
contains "$tmp/captured.typ" "  date: [$(date +%Y-%m-%d)],"
pass 'absent date defaults to today'
run_pdf -o "$tmp/toc.pdf" -- --toc
contains "$tmp/captured.typ" '#outline('
pass 'extra Pandoc arguments forwarded'

ln -s "$repo/org2pdf" "$tmp/chain/first"
ln -s first "$tmp/chain/second"
"$BASH" "$tmp/chain/second" "$tmp/input.org" -o "$tmp/symlink.pdf"
grep -Fq '#let accent = rgb(' "$tmp/captured.typ" || fail 'real layout was not included'
[[ -s "$tmp/symlink.pdf" ]] || fail 'symlink invocation did not reach compiler'
pass 'PDF chained relative and absolute symlinks'

for option in -o --output -e --engine; do
    expect_error "$option needs a value" run_pdf "$option"
    expect_error "$option needs a value" run_pdf "$option" ''
    expect_error "$option needs a value" run_pdf "$option" --help
done
pass 'PDF missing option values'

cp "$repo/org2pdf" "$tmp/bin/standalone"
expect_error 'pdf-layout.typ not found' "$BASH" "$tmp/bin/standalone" "$tmp/input.org"
pass 'missing PDF helper error'

echo 'All org2pdf smoke tests passed.'
