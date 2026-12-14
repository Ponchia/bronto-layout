#!/usr/bin/env bash
# Documentation gate for every tracked Markdown file outside the frozen
# docs/archive record: markdownlint-cli2 (pinned; runs wherever Node runs, CI
# included) and, where the Bronto doccheck stack is installed, lychee --offline
# and codespell. Vale prose findings are advice: run
# `doccheck <changed files>` for them.
set -uo pipefail
cd "$(dirname "$0")/.."

files=()
while IFS= read -r file; do
  files+=("$file")
done < <(git ls-files -- '*.md' ':!docs/archive/**')

fail=0
if command -v npx >/dev/null 2>&1; then
  npx --yes markdownlint-cli2@0.23.3 "${files[@]}" || fail=1
elif [ -n "${CI-}" ]; then
  echo "docs-check: npx is required in CI" >&2
  fail=1
else
  echo "docs-check: npx is not installed here; markdownlint skipped" >&2
fi
if command -v doccheck >/dev/null 2>&1; then
  doccheck --no-markdownlint --no-vale "${files[@]}" || fail=1
else
  echo "docs-check: doccheck is not installed here; lychee and codespell skipped" >&2
fi
exit "$fail"
