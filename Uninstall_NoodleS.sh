#!/usr/bin/env bash
set -euo pipefail
cd "$(dirname "$0")"

.venv/bin/python -m noodles.uninstall "$@"
rm -rf .venv
echo "NoodleS removed. Source files and saved documents are still in place."
