#!/bin/bash
# Serves the benchmark fixtures at http://localhost:8765 (Debug builds only allow local networking).
set -euo pipefail
cd "$(dirname "$0")"
./make-fixtures.sh >/dev/null
exec python3 fixture_server.py "${1:-8765}"
