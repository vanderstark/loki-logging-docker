#!/bin/bash
# deploy-agent.sh — Deploy Promtail agent ke 1 server
# Usage: ./deploy-agent.sh 10.0.1.10
# Bulk:   ./deploy-agent.sh --bulk servers.txt
set -e
ip="$1"
shift || true

# 1. Jalankan langsung di server target
ssh root@"$ip" 'bash -s' <<'ENDSSH'
# Install docker jika belum ada
command -v docker >/dev/null 2>&1 || curl -fsSL https://get.docker.com | sh

# Cek koneksi ke Loki server pusat (Ganti IP sesuai server Anda)
LOKI_URL="${LOKI_URL:-http://10.0.0.5:3100/loki/api/v1/push}"

# Buat config promtail
mkdir -p /opt/promtail
cat > /opt/promtail/config.yml << PROMTAILCONF
server:
  http_listen_port: 9080
  grpc_listen_port: 0
positions:
  filename: /tmp/positions.yaml
clients:
  - url: ${LOKI_URL}
    batchwait: 1s
    batchsize: 102400
scrape_configs:
  - job_name: system
    static_configs:
      - targets:
          - localhost
        labels:
          job: varlogs
          host: "${HOSTNAME:-unknown}"
          __path__: /var/log/*log
PROMTAILCONF

# Run container (gunakan -v untuk mount tambahan jika perlu)
docker stop promtail 2>/dev/null || true
docker rm promtail 2>/dev/null || true
docker run -d \
  --name promtail \
  --restart unless-stopped \
  -p 9080:9080 \
  -v /opt/promtail/config.yml:/etc/promtail/config.yml:ro \
  -v /var/log:/var/log:ro \
  grafana/promtail:latest \
  -config.file=/etc/promtail/config.yml

echo "✅ Promtail aktif di $HOSTNAME (IP: $ip)"
ENDSSH