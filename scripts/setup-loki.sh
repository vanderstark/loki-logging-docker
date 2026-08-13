#!/bin/bash
set -euo pipefail

# =============================================================================
# setup-loki.sh — Install Loki + Promtail + Grafana (Docker) di server pusat
# Target: Ubuntu 24.04
# =============================================================================

echo "=========================================="
echo "🚀 Setup Loki Logging Stack (Docker)"
echo "=========================================="

# 1. Cek Docker
if ! command -v docker >/dev/null 2>&1; then
  echo "❌ Docker tidak ditemukan. Install dulu:"
  echo "   curl -fsSL https://get.docker.com | sh"
  exit 1
fi

echo "✅ Docker terdeteksi: $(docker --version)"

# 2. Cek Docker Compose
if ! docker compose version >/dev/null 2>&1; then
  echo "❌ Docker Compose tidak ditemukan."
  exit 1
fi
echo "✅ Docker Compose tersedia"

# 3. Setup direktori
DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
cd "$DIR"

# 4. Pull images & start stack
echo "🔄 Pulling images & starting stack..."
docker compose pull -q
docker compose up -d

# 5. Tunggu service siap
echo "⏳ Menunggu Loki siap..."
for i in $(seq 1 30); do
  if curl -sf "http://localhost:3100/ready" >/dev/null 2>&1; then
    echo "  ✅ Loki siap di :3100"
    break
  fi
  sleep 2
  [ "$i" -eq 30 ] && echo "  ⚠️ Loki belum siap (30 detik) — cek: docker compose logs loki"
done

echo ""
echo "=========================================="
echo "🎉 Loki Logging Stack Siap!"
echo "=========================================="
echo "  ⌨️  Grafana : http://localhost:3000  (admin / admin123)"
echo "  📊 Loki    : http://localhost:3100"
echo "  📝 Promtail: mengirim log lokal ke Loki"
echo ""
echo "  Cek status: docker compose ps"
echo "  Cek log   : docker compose logs -f"
echo "=========================================="