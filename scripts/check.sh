#!/usr/bin/env bash
# Checks the repository against its rules: the scripts against
# scripts/README.md's (each one's first lines and header, and that an index
# lists it); the docs' layout, which myLab serves (only README.md pages under
# docs/ and projects/*/docs/, and each project's docs/README.md); and that
# every relative link in a Markdown file leads to something that exists. Runs
# shellcheck too, when it's installed.
#
# Usage: scripts/check.sh
#   It prints each problem, and exits with 1 if there's any.
#
# Changes:  nothing
# Needs:    bash, find, grep, awk; shellcheck, if installed
# Re-runs:  safe
set -euo pipefail

root=$(cd "$(dirname "$0")/.." && pwd)
cd "$root"
problems=0
problem() { echo "$1: $2"; problems=$((problems + 1)); }

# Every kept script: under scripts/ and projects/*/scripts/, the template aside.
scripts=$(find scripts projects -type f -name '*.sh' ! -name '_template.sh' \
  \( -path 'scripts/*' -o -path 'projects/*/scripts/*' \) 2>/dev/null | sort)

for s in $scripts; do
  [ "$(head -1 "$s")" = '#!/usr/bin/env bash' ] || problem "$s" "the first line isn't #!/usr/bin/env bash"
  grep -qx 'set -euo pipefail' "$s" || problem "$s" "has no 'set -euo pipefail'"
  [ -x "$s" ] || problem "$s" "isn't executable: chmod +x $s"

  # A remote part is described by its local script's header, and listed with it.
  case $s in *.remote.sh) continue ;; esac

  sed -n 2p "$s" | grep -q '^# .' || problem "$s" "has no header: a comment from its second line, saying what it does"
  grep -q '^# Usage: ' "$s" || problem "$s" "its header has no '# Usage:' line"
  grep -q '^# Changes: ' "$s" || problem "$s" "its header has no '# Changes:' line"

  # Listed in its index: scripts/README.md, or its project's docs/README.md.
  case $s in
    projects/*) index="projects/$(echo "$s" | cut -d/ -f2)/docs/README.md" ;;
    *) index=scripts/README.md ;;
  esac
  file=$(basename "$s")
  if [ ! -f "$index" ]; then
    problem "$s" "$index doesn't exist, so nothing lists it"
  elif ! grep -qF "$file" "$index"; then
    problem "$s" "$index doesn't list it"
  fi
done

# The docs' layout. myLab serves docs/ and each projects/<project>/docs/ with
# their folders as the navigation and README.md files as the pages, and
# ignores every other Markdown file: the records' templates are the only ones
# kept on purpose.
for d in docs projects/*/docs; do
  [ -d "$d" ] || continue
  while IFS= read -r md; do
    problem "$md" "isn't a page, since only README.md files are: make it ${md%.md}/README.md"
  done < <(find "$d" -type f -name '*.md' ! -name README.md ! -name _template.md | sort)
done

# Each project's docs are in its docs/README.md, and its own README.md points
# there, for whoever opens the folder on the forge.
for p in projects/*/; do
  [ -d "$p" ] || continue
  p=${p%/}
  [ -f "$p/docs/README.md" ] || problem "$p" "has no docs/README.md, the page of what runs there"
  if [ ! -f "$p/README.md" ]; then
    problem "$p" "has no README.md that points to docs/README.md"
  elif ! grep -qE '\]\((\./)?docs(/|/README\.md)?\)' "$p/README.md"; then
    problem "$p/README.md" "doesn't link to docs/, where the project's docs are"
  fi
done

# Every relative link in a Markdown file leads to a file or folder that
# exists: [text](path), [text](path#heading), and [text](/path) from the
# repository's root, as myLab reads them too. Links in code are examples,
# and a link with a <placeholder> is a template's.
markdown_links() {
  find . -type f -name '*.md' ! -path './.git/*' ! -path './tmp/*' -print0 | sort -z |
    xargs -0 awk '
      FNR == 1 { fence = 0 }
      /^[ \t]*(```|~~~)/ { fence = !fence; next }
      fence { next }
      {
        line = $0
        gsub(/`[^`]*`/, "", line)
        while (match(line, /\]\([^) \t]+/)) {
          printf "%s\t%d\t%s\n", substr(FILENAME, 3), FNR, substr(line, RSTART + 2, RLENGTH - 2)
          line = substr(line, RSTART + RLENGTH)
        }
      }'
}
while IFS=$'\t' read -r md line link; do
  case $link in
    *://*|mailto:*|'#'*|*'<'*) continue ;;
    /*) target=.${link%%#*} ;;
    *) target=$(dirname "$md")/${link%%#*} ;;
  esac
  [ -e "$target" ] || problem "$md:$line" "links to $link, which doesn't exist"
done < <(markdown_links)

if command -v shellcheck >/dev/null; then
  for s in $scripts scripts/_template.sh; do
    shellcheck -x "$s" >/dev/null 2>&1 || { problem "$s" "shellcheck finds problems: shellcheck -x $s"; }
  done
else
  echo "note: shellcheck isn't installed, so it wasn't run"
fi

if [ "$problems" -gt 0 ]; then
  echo "$problems problem(s)" >&2
  exit 1
fi
echo "scripts, docs and links: all good"
