#!/usr/bin/env bash
set -euo pipefail
cd "$(dirname "$0")"

if [ ! -x ".venv/bin/python" ]; then
    python3 --version >/dev/null 2>&1 || { echo "Install Python 3.12 and try again."; exit 1; }
    python3 -m venv .venv
fi

.venv/bin/python -m ensurepip --upgrade
.venv/bin/python -m pip install -r requirements.txt
.venv/bin/python -m noodles.install_bridge "$@"
# .noodles file association is Windows-only; skip on Linux.
echo "Ready. Run ./Launch_NoodleS.sh"
