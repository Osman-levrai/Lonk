#!/bin/bash
# Lance Lonk Engine sur http://localhost:8765 (requis pour ouvrir/écrire le projet)
ROOT="$(cd "$(dirname "$0")/.." && pwd)"
cd "$ROOT"
echo ""
echo "Lonk Engine → http://localhost:8765/tools/lonk_engine/index.html"
echo "Racine projet : $ROOT"
echo "Ctrl+C pour arrêter"
echo ""
if command -v python3 >/dev/null; then
  python3 -m http.server 8765
else
  python -m http.server 8765
fi
