# 📊 Loki Logging Stack (Docker) — Tutorial

> 📚 **2 Versi:** 🅰️ Otomatis (script) | 🅱️ Manual (step-by-step) — semua dalam **bahasa Indonesia**, perintahnya **English command**

---

## 📖 Daftar Isi

1. [Arsitektur](#-arsitektur)
2. [Prasyarat](#-prasyarat)
3. [🅰️ Setup Server Pusat](#️-a-setup-server-pusat-otomatis-script)
4. [🅱️ Setup Server Pusat (Manual)](#️-b-setup-server-pusat-manual)
5. [Agent Deployment (Server Target)](#-agent-deployment-server-target)
6. [Dashboard & Query](#-dashboard--query-contoh)
7. [Troubleshooting](#-troubleshooting)

---

## 🧱 Arsitektur

```
Server Pusat (10.0.0.5):              Server Target (170 server)
  Docker Compose                      Promtail agent (Docker)
  ├── Loki        (port 3100)         ├── /var/log/ (mount read-only)
  ├── Promtail    (port 9080)         └── push heartbeat ──┐
  ├── Grafana     (port 3000)                           │
  └── Datasource Loki                                   │
                                                        ▼
                                                      Loki (pusat)
                                                        │
                                                        ▼
                                                      Grafana (query log)
```

---

## ✅ Prasyarat

- **Ubuntu 24.04** (LTS)
- **Docker + Docker Compose** terinstall
- **SSH root access** ke server pusat
- Port yang harus terbuka di server pusat: `3000`, `3100`, `9080`

---

## 🅰️ A. Setup Server Pusat (Otomatis — Script)

```bash
cd loki-logging-docker

# 1. Beri permission script
chmod +x scripts/setup-loki.sh

# 2. Jalankan
./scripts/setup-loki.sh
```

Script ini akan:
1. Cek Docker & Docker Compose ada
2. `docker compose pull` (Loki, Promtail, Grafana)
3. `docker compose up -d` (start stack)
4. Tunggu sampai Loki ready (port 3100)

> ⏳ Proses butuh 2-5 menit (tergantung jaringan download image).

### 🔐 Akses Web UI
```
URL     : http://SERVER_PUSAT_IP:3000
Username: admin
Password: admin123 (bisa diubah setelah login pertama)
```

---

## 🅱️ B. Setup Server Pusat (Manual)

Jika tidak ingin pakai script, ikuti langkah berikut:

```bash
# 1. (Opsional) Install Docker
curl -fsSL https://get.docker.com | sh

# 2. (Opsional) Install Docker Compose
sudo apt install docker-compose-plugin -y

# 3. Start stack
cd loki-logging-docker
docker compose up -d

# 4. Cek service
docker compose ps
# Harus ada 3 container: loki, promtail, grafana-logs
```

---

## 📦 Agent Deployment (Server Target)

Promtail agent **harus diinstall di setiap server target** (170 server). Agent ini akan menerukan log ke Loki pusat via HTTP.

### 🅰️ Opsi 1 — Deploy ke 1 Server Target (Otomatis)

```bash
cd loki-logging-docker/scripts

# Install agent ke 1 server via SSH:
chmod +x install-agent.sh
./install-agent.sh 10.0.1.10
```

### 🅱️ Opsi 2 — Deploy ke Banyak Server (Bulk)

```bash
# 1. Siapkan daftar IP server target:
cp servers.txt.example servers.txt
nano servers.txt   # isi IP server Anda

# 2. Deploy ke semua server sekaligus:
chmod +x deploy-bulk.sh
./deploy-bulk.sh servers.txt
```

> 🔑 **Requirement**: SSH `root` key-based passwordless ke semua server target.

### 🅲 Opsi Manual — Langsung di Server Target

Jika tidak punya SSH access otomatis, lakukan manual di tiap server target:

```bash
# 1. Install Docker (jika belum ada)
curl -fsSL https://get.docker.com | sh

# 2. Buat config Promtail
sudo mkdir -p /opt/promtail
sudo tee /opt/promtail/config.yml > /dev/null << 'EOF'
server:
  http_listen_port: 9080
  grpc_listen_port: 0

positions:
  filename: /tmp/positions.yaml

clients:
  - url: http://10.0.0.5:3100/loki/api/v1/push  # Ganti IP ke server pusat Loki
    batchwait: 1s
    batchsize: 102400

scrape_configs:
  - job_name: system
    static_configs:
      - targets:
          - localhost
        labels:
          job: varlogs
          host: "10.0.1.10"
          __path__: /var/log/*log
EOF

# 3. Jalankan container Promtail agent
docker run -d \
  --name promtail \
  --restart unless-stopped \
  -p 9080:9080 \
  -v /opt/promtail/config.yml:/etc/promtail/config.yml:ro \
  -v /var/log:/var/log:ro \
  grafana/promtail:latest \
  -config.file=/etc/promtail/config.yml

# 4. Verifikasi agent jalan
docker logs promtail --tail 10
```

---

## 📊 Dashboard & Query Contoh

Setelah semua server target terhubung, buka **`http://SERVER_PUSAT:3000`** → dashboard Grafana sudah otomatis terhubung ke Loki.

### 🔍 Query Log Contoh

Query di **Explore** tab ( Grafana ), pilih datasource **Loki**:

| Tujuan | Query |
|--------|-------|
| Semua log error | `{job="varlogs"} |= "error"` |
| Log dari server tertentu | `{host="10.0.1.10"} |= "ERROR"` |
| Log SSH brute-force | `{job="auth"} \|= "Failed password"` |
| Log aplikasi CCC Laravel | `{job="varlogs"} \|= "/var/www/html/ccc/storage/logs/laravel.log"` |
| Hitung error per server | `count_over_time({job="varlogs"} \|= "error"[5m])` |

### 📈 Dashboard Siap Pakai
Import dashboard JSON di folder `dashboards/loki-log-dashboard.json` lewat:
- Grafana UI → **+ Import** → upload file JSON

---

## 🐞 Troubleshooting

| Masalah | Solusi |
|---------|--------|
| Agent gagal connect ke Loki | Cek `ufw allow 3100 from <IP_TARGET>` di server pusat |
| Log tidak sampai ke Grafana | Cek `docker logs promtail` di server target — error URL? |
| High memory Loki | Tambah resource disk/RAM, atau turunkan `retention_period` di loki-config.yml |
| Container error "port already in use" | Cek `docker compose down -v`, lalu ulangi `docker compose up -d` |
| SSH connection refused | Pastikan SSH aktif, key-based auth terpasang, firewall terbuka |

---

## 📋 Ringkasan Tahapan

```
Server Pusat (10.0.0.5):
  1. ./scripts/setup-loki.sh  → Loki + Promtail + Grafana jalan
  2. Akses http://10.0.0.5:3000 → admin/admin123
  3. Setup firewall: ufw allow {3000,3100,9080}

Server Target (170 server):
  4. ./scripts/deploy-bulk.sh servers.txt → Promtail agent terpasang di semua server
  (atau manual install-agent.sh via SSH)

Verifikasi:
  5. Cek http://10.0.0.5:3000 → Explore tab → cari log dari target server
  6. Semua log kini terpusat di satu dashboard! 🎉
```

---

## 🔗 Referensi

- [Grafana Loki Documentation](https://grafana.com/docs/loki/latest/)
- [Promtail Configuration](https://grafana.com/docs/loki/latest/docs/agent/)
- [Grafana Explore Log Queries](https://grafana.com/docs/grafana/latest/explore/)
- [anthropics/claude-plugins-official](https://github.com/anthropics/claude-plugins-official) — Kumpulan plugin & skill resmi Anthropic untuk AI agent automation

---

> ⚠️ **Catatan**: Tutorial ini bersifat edukasi. Sesuaikan IP, konfigurasi, dan security policy dengan lingkungan Anda. Untuk sistem produksi, tambahkan TLS/observability alert di Promtail.