#!/bin/bash
set -euo pipefail

# =============================================================================
# deploy-bulk.sh — Deploy Promtail agent ke BANYAK server sekaligus (Docker)
# Jalankan dari SERVER PUSAT (tempat Loki berjalan)
#
# USAGE:
#   ./deploy-bulk.sh servers.txt
#
# Requirement: SSH root access ke semua server target (key-based, passwordless)
# =============================================================================

FILE="${1:?Usage: ./deploy-bulk.sh <servers.txt>}"

if [ ! -f "$FILE" ]; then
  echo "❌ File $FILE tidak ditemukan."
  exit 1
fi

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
SERVERS=$(grep -v '^#' "$FILE" | grep -v '^$')
TOTAL=$(echo "$SERVERS" | wc -l)
SUCCESS=0
FAILED=0

echo "🔄 Bulk deploy Promtail ke $TOTAL server..."
echo ""

for ip in $SERVERS; do
  echo "🚀 Deploy ke $ip..."
  if bash "$SCRIPT_DIR/install-agent.sh" "$ip"; then
    echo "  ✅ Berhasil"
    SUCCESS=$((SUCCESS+1))
  else
    echo "  ❌ Gagal"
    FAILED=$((FAILED+1))
  fi
  echo ""
done

echo "=========================================="
echo "📊 Ringkasan Deploy"
echo "=========================================="
echo "  Total   : $TOTAL"
echo "  Berhasil: $SUCCESS"
echo "  Gagal   : $FAILED"
echo "=========================================="