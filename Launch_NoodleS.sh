#!/usr/bin/env bash
set -euo pipefail
cd "$(dirname "$0")"

if [ ! -x ".venv/bin/python" ]; then
    echo "Python environment not found. Run ./Install_NoodleS.sh first."
    exit 1
fi

.venv/bin/python NoodleS.pyw
