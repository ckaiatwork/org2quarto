#!/usr/bin/env bash
# shellcheck disable=SC2329 # Test functions are dispatched by name in a child shell.
# Regression tests: real Pandoc conversion with a controlled Quarto CLI.
# Run with /bin/bash and PATH Bash to check both supported shell versions.
set -euo pipefail
repo=$(cd "$(dirname "$0")/.." && pwd -P)
fail() { echo "FAIL: $*" >&2; exit 1; }
contains() { grep -Fqx -- "$2" "$1" || fail "$1 missing: $2"; }

if [[ ${1:-} == --case ]]; then
    tmp=$(mktemp -d "${TMPDIR:-/tmp}/org2quarto-smoke.XXXXXX")
    tmp=$(cd "$tmp" && pwd -P)
    trap 'rm -rf "$tmp"' EXIT
    mkdir -p "$tmp/doc" "$tmp/bin" "$tmp/shared extensions"
    cat > "$tmp/bin/quarto" <<'QUARTO'
#!/usr/bin/env bash
set -eu
if [ "$1" = add ]; then
    mkdir -p _extensions
    printf '%s\n' "$2" >> _extensions/installed
    exit
fi
[ "$1" = render ] || exit 20
[ -s "$2" ] || exit 21
if [ -n "${EXPECT_EXT:-}" ]; then
    [ "$(cd _extensions && pwd -P)" = "$EXPECT_EXT" ] || exit 22
fi
[ "${FAIL_RENDER:-0}" = 0 ] || exit 23
printf 'rendered\n' > "$RENDER_MARKER"
QUARTO
    chmod +x "$tmp/bin/quarto"
    PANDOC=$(command -v pandoc)
    export QUARTO="$tmp/bin/quarto" PANDOC RENDER_MARKER="$tmp/rendered"
    printf '#+TITLE: Smoke\n#+DATE: 2020-01-01\n* Heading\nBody.\n' > "$tmp/doc/note.org"
    run_quarto() { "$BASH" "$repo/org2quarto" "$tmp/doc/note.org" "$@"; }
    expect_error() {
        local diagnostic=$1
        shift
        if "$@" > "$tmp/stdout" 2> "$tmp/stderr"; then fail "expected error: $diagnostic"; fi
        if [[ -n "$diagnostic" ]]; then
            grep -Fq -- "$diagnostic" "$tmp/stderr" || fail "missing diagnostic: $diagnostic ($(< "$tmp/stderr"))"
        fi
    }

    metadata() {
        cat > "$tmp/doc/note.org" <<'ORG'
#+TITLE: A \back path "quoted"
#+AUTHOR: A \person
#+DATE: \today
* Heading
Body.
ORG
        run_quarto -k
        [[ -f "$RENDER_MARKER" ]] || fail 'render not called'
        contains "$tmp/doc/note.qmd" 'title: "A \\back path \"quoted\""'
        contains "$tmp/doc/note.qmd" 'author: "A \\person"'
        contains "$tmp/doc/note.qmd" 'date: "today"'
        # shellcheck disable=SC2016 # Pandoc template variable, not a shell variable.
        printf '$title$\n' > "$tmp/title.template"
        # Disable Markdown interpretation of LaTeX and smart quotes to check YAML round-tripping.
        "$PANDOC" "$tmp/doc/note.qmd" -f markdown-raw_tex-smart -t plain -s --template="$tmp/title.template" > "$tmp/title"
        contains "$tmp/title" 'A \back path "quoted"'
    }
    nested_keys() {
        printf 'format:\n  html:\n    title: Nested\n    author: Nested\n    date: yesterday' > "$tmp/options.yaml"
        run_quarto -k -c "$tmp/options.yaml"
        contains "$tmp/doc/note.qmd" 'title: "Smoke"'
        contains "$tmp/doc/note.qmd" 'date: "2020-01-01"'
        contains "$tmp/doc/note.qmd" '    date: yesterday'
        ! grep -q '^format: html' "$tmp/doc/note.qmd" || fail 'format overwritten'
    }
    top_level_keys() {
        printf 'title: Config title\nauthor: Config author\ndate: 2000-01-01\nformat: html\n' > "$tmp/options.yaml"
        run_quarto -k -c "$tmp/options.yaml"
        [[ -f "$RENDER_MARKER" ]] || fail 'render not called'
        contains "$tmp/doc/note.qmd" 'title: Config title'
        [[ $(grep -c '^title:' "$tmp/doc/note.qmd") = 1 ]] || fail 'duplicate title'
        [[ $(grep -c '^date:' "$tmp/doc/note.qmd") = 1 ]] || fail 'duplicate date'
    }
    symlinks() {
        ln -s "$repo/org2quarto" "$tmp/bin/first"
        ln -s first "$tmp/bin/second"
        "$BASH" "$tmp/bin/second" "$tmp/doc/note.org" -k
        contains "$tmp/doc/note.qmd" 'title: "Smoke"'
        [[ -f "$RENDER_MARKER" ]] || fail 'symlink invocation did not render'
    }
    missing_values() {
        local opt
        for opt in -c --config -t --to -o --output -e --extension -x --extensions-dir; do
            expect_error "$opt needs a value" run_quarto "$opt"
            expect_error "$opt needs a value" run_quarto "$opt" ''
            expect_error "$opt needs a value" run_quarto "$opt" -k
        done
    }
    extension_link() {
        export EXPECT_EXT="$tmp/shared extensions"
        run_quarto -x "$EXPECT_EXT"
        [[ -f "$RENDER_MARKER" ]] || fail 'render not called'
        [[ ! -L "$tmp/doc/_extensions" ]] || fail 'temporary extension link leaked'
        [[ ! -e "$tmp/doc/note.qmd" ]] || fail 'qmd leaked'
    }
    extension_failure() {
        export EXPECT_EXT="$tmp/shared extensions" FAIL_RENDER=1
        expect_error '' run_quarto -x "$EXPECT_EXT"
        [[ ! -L "$tmp/doc/_extensions" ]] || fail 'extension link leaked after render error'
        [[ ! -e "$tmp/doc/note.qmd" ]] || fail 'qmd leaked after render error'
        PANDOC=/usr/bin/false expect_error '' run_quarto -x "$EXPECT_EXT"
        [[ ! -L "$tmp/doc/_extensions" ]] || fail 'extension link leaked after Pandoc error'
    }
    existing_extensions() {
        export EXPECT_EXT="$tmp/shared extensions"
        ln -s "$EXPECT_EXT" "$tmp/doc/_extensions"
        run_quarto -x "$EXPECT_EXT"
        [[ -L "$tmp/doc/_extensions" ]] || fail 'preexisting extension link removed'
        rm "$tmp/doc/_extensions"
        mkdir "$tmp/doc/_extensions"
        EXPECT_EXT="$tmp/doc/_extensions" run_quarto -x "$tmp/doc/_extensions"
        [[ -d "$tmp/doc/_extensions" ]] || fail 'preexisting extension dir removed'
    }
    extension_conflict() {
        mkdir "$tmp/doc/_extensions"
        expect_error 'already exists' run_quarto -x "$tmp/shared extensions"
        [[ -d "$tmp/doc/_extensions" ]] || fail 'existing extensions damaged'
        [[ ! -f "$RENDER_MARKER" ]] || fail 'ignored conflicting extensions'
        rmdir "$tmp/doc/_extensions"
        ln -s "$tmp/missing" "$tmp/doc/_extensions"
        expect_error 'already exists' run_quarto -x "$tmp/shared extensions"
        [[ -L "$tmp/doc/_extensions" ]] || fail 'broken preexisting link removed'
    }
    extension_options() {
        expect_error 'cannot combine' run_quarto -e example/extension -x "$tmp/shared extensions"
        [[ ! -e "$tmp/doc/_extensions" ]] || fail 'extension installed before validation'
        run_quarto -e one/extension -e two/extension
        contains "$tmp/doc/_extensions/installed" 'one/extension'
        contains "$tmp/doc/_extensions/installed" 'two/extension'
    }
    overwrite_guard() {
        printf 'keep me\n' > "$tmp/doc/note.qmd"
        expect_error 'refusing to overwrite' run_quarto -x "$tmp/shared extensions"
        contains "$tmp/doc/note.qmd" 'keep me'
        [[ ! -L "$tmp/doc/_extensions" ]] || fail 'extension link created before overwrite guard'
        rm "$tmp/doc/note.qmd"
        ln -s "$tmp/missing.qmd" "$tmp/doc/note.qmd"
        expect_error 'refusing to overwrite' run_quarto
        [[ ! -e "$tmp/missing.qmd" ]] || fail 'followed broken qmd symlink'
    }
    missing_helper() {
        cp "$repo/org2quarto" "$tmp/bin/standalone"
        expect_error 'figure-width.lua not found' "$BASH" "$tmp/bin/standalone" "$tmp/doc/note.org"
    }
    bundled_pandoc() {
        # Simulate a standalone Quarto install: no pandoc on PATH, only Quarto's
        # bundled tools/<arch>/pandoc. Skip when the system PATH already has one.
        PATH="/usr/bin:/bin" command -v pandoc >/dev/null && return 0
        local arch qdir
        arch=$(uname -m); [[ $arch == arm64 ]] && arch=aarch64
        qdir="$tmp/qt/bin"
        mkdir -p "$qdir/tools/$arch"
        ln -s "$(command -v pandoc)" "$qdir/tools/$arch/pandoc"
        cat > "$qdir/quarto" <<'QUARTO'
#!/usr/bin/env bash
case "${1:-}" in
    --paths) printf '%s\n' "$(cd "$(dirname "$0")" && pwd)"; exit 0 ;;
    render)  : > "$QUARTO_RENDER_MARKER"; exit 0 ;;
    *)       exit 0 ;;
esac
QUARTO
        chmod +x "$qdir/quarto"
        ( unset PANDOC
          PATH="/usr/bin:/bin:$qdir" QUARTO="$qdir/quarto" QUARTO_RENDER_MARKER="$tmp/bundled-rendered" \
            "$BASH" "$repo/org2quarto" "$tmp/doc/note.org" ) || fail 'bundled pandoc fallback failed'
        [[ -f "$tmp/bundled-rendered" ]] || fail 'bundled pandoc fallback did not render'
    }
    "$2"
    echo "ok - $2 ($BASH_VERSION)"
    exit
fi

command -v pandoc >/dev/null || fail 'pandoc required for smoke tests'
failed=0
for test in metadata nested_keys top_level_keys symlinks missing_values extension_link extension_failure existing_extensions extension_conflict extension_options overwrite_guard missing_helper bundled_pandoc; do
    if ! "$BASH" "$0" --case "$test"; then failed=$((failed + 1)); fi
done
if ! "$BASH" "$repo/tests/pdf-smoke.sh"; then failed=$((failed + 1)); fi
[[ $failed = 0 ]] || fail "$failed test groups failed"
echo "All smoke tests passed ($BASH_VERSION)."
