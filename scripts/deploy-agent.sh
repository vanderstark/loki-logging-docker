#!/bin/bash
set -euo pipefail

# =============================================================================
# deploy-agent.sh — Deploy Promtail agent ke target server (Docker)
# Jalankan dari server pusat Loki.
#
# USAGE:
#   ./deploy-agent.sh <IP_SERVER_TARGET>            # single server
#   ./deploy-agent.sh --bulk <FILE_SERVERS.txt>     # bulk deploy
# =============================================================================

LOKI_URL="http://10.0.0.5:3100/loki/api/v1/push"  # Ganti IP server pusat!
INTERVAL="${INTERVAL:-60}"                          # scrape interval detik

if [ "${1:-}" == "--bulk" ]; then
  FILE="${2:?Butuh file daftar IP}"
  if [ ! -f "$FILE" ]; then
    echo "❌ File $FILE tidak ditemukan."
    exit 1
  fi
  SERVERS=$(grep -v '^#' "$FILE" | grep -v '^$' | tr '\n' ' ')
  echo "🔄 Bulk deploy ke $(echo "$SERVERS" | wc -w) server..."
  for ip in $SERVERS; do
    deploy_one "$ip"
  done
  echo "✅ Bulk deploy selesai."
  exit 0
fi

deploy_one() {
  local ip="$1"
  echo "🚀 Deploy Promtail agent ke $ip..."

  ssh -o StrictHostKeyChecking=no -o ConnectTimeout=15 "root@$ip" << ENDSSH
set -e

# --- 1. Install Docker (jika belum ada) ---
if ! command -v docker >/dev/null 2>&1; then
  echo "  ⏳ Install Docker..."
  curl -fsSL https://get.docker.com | sh
fi
docker --version

# --- 2. Buat config Promtail ---
mkdir -p /opt/promtail
cat > /opt/promtail/config.yml << 'YAMLEOF'
server:
  http_listen_port: 9080
  grpc_listen_port: 0

positions:
  filename: /tmp/positions.yaml

clients:
  - url: $LOKI_URL
    batchwait: 1s
    batchsize: 102400

scrape_configs:
  - job_name: system
    static_configs:
      - targets:
          - localhost
        labels:
          job: varlogs
          __path__: /var/log/*log
          host: "$ip"
YAMLEOF

# --- 3. Run Promtail container ---
docker stop promtail 2>/dev/null || true
docker rm promtail 2>/dev/null || true
docker run -d \\
  --name promtail \\
  --restart unless-stopped \\
  -p 9080:9080 \\
  -v /opt/promtail/config.yml:/etc/promtail/config.yml:ro \\
  -v /var/log:/var/log:ro \\
  -v /tmp/positions.yaml:/tmp/positions.yaml \\
  grafana/promtail:latest \\
  -config.file=/etc/promtail/config.yml

echo "  ✅ Promtail agent aktif di $ip"
ENDSSH

  if [ $? -eq 0 ]; then
    echo "  ✅ Berhasil → $ip"
  else
    echo "  ❌ Gagal → $ip"
  fi
}

deploy_one "$1"