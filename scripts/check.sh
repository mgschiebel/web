#!/usr/bin/env bash
# Local CI: purity by construction (no non-.blood sources), then compiler checks.
set -euo pipefail
cd "$(dirname "$0")/.."
if find . -path ./.blood -prune -o -type f \( -name '*.js' -o -name '*.ts' -o -name '*.rs' -o -name '*.py' \) -print | grep -q .; then
    echo "check: non-Blood deliverable source found" >&2
    exit 1
fi
blood check
blood test
blood lint
