#!/usr/bin/env bash
# Local CI: purity by construction (no non-.blood sources), crypto-free sources, then compiler checks.
set -euo pipefail
cd "$(dirname "$0")/.."
if find . -path ./.blood -prune -o -type f \( -name '*.js' -o -name '*.ts' -o -name '*.rs' -o -name '*.py' \) -print | grep -q .; then
    echo "check: non-Blood deliverable source found" >&2
    exit 1
fi
# web holds no secrets: the only std.crypto use allowed is the constant-time compare.
if grep -rn 'std\.crypto\.' --include='*.blood' . \
    | grep -v '_tests\.blood' \
    | grep -v 'std\.crypto\.ct_eq' \
    | grep -q .; then
    echo "check: std.crypto use outside web.auth.token_eq" >&2
    exit 1
fi
blood check
blood test
blood lint
