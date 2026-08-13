# 📊 Loki Logging Stack (Docker)

**Panduan setup Loki + Promtail + Grafana untuk log terpusat — Docker Compose di Ubuntu 24.04.**

> 💡 Ideal untuk **Datacenter 170 server** — satu server pusat menampung semua log dari server target via Promtail agent (Docker).

---

## 📂 Struktur Repo

```
loki-logging-docker/
├── README.md
├── TUTORIAL.md
├── docker-compose.yml
├── loki-config.yml
├── promtail-config.yml
├── provisioning/
│   ├── datasources/loki-datasource.yml
│   └── dashboards/dashboard-provider.yml
├── dashboards/
│   └── loki-log-dashboard.json
└── scripts/
    ├── setup-loki.sh            # 🅰️ Install stack di server pusat
    ├── install-agent.sh         # 🅱️ Install agent di 1 server target
    ├── deploy-bulk.sh           # Deploy agent ke banyak server
    ├── deploy-agent.sh          # Deploy agent via SSH (single/bulk)
    └── servers.txt.example      # Template daftar IP server target
```

---

## 🚀 Quick Start

```bash
cd loki-logging-docker

# Start semua service (Loki + Promtail + Grafana)
chmod +x scripts/setup-loki.sh
./scripts/setup-loki.sh

# Akses: http://localhost:3000 → login admin / admin123
```

---

## 🔌 Deploy Agent ke Server Target

```bash
# 1. Buat file daftar IP
cp scripts/servers.txt.example scripts/servers.txt
nano scripts/servers.txt

# 2. Deploy agent ke semua server (dari server pusat)
chmod +x scripts/deploy-bulk.sh scripts/install-agent.sh
./scripts/deploy-bulk.sh scripts/servers.txt
```

Lihat **[TUTORIAL.md](TUTORIAL.md)** untuk panduan lengkap.

---

## 🔗 Referensi

- [Grafana Loki Docs](https://grafana.com/docs/loki/latest)
- [Promtail Configuration](https://grafana.com/docs/loki/latest/docs/agent)
- [Grafana Dashboards](https://grafana.com/grafana/dashboards/)
- [anthropics/claude-plugins-official](https://github.com/anthropics/claude-plugins-official) — Kumpulan plugin & skill resmi Anthropic

---

## 🔗 Repo Terkait (Monitoring Stack Kami)

| Repo | Deskripsi |
|------|-----------|
| [prometheus-grafana-docker](https://github.com/vanderstark/prometheus-grafana-docker) | Prometheus + Grafana (metrics) |
| [uptime-kuma-docker](https://github.com/vanderstark/uptime-kuma-docker) | Uptime monitoring |
| [loki-logging-docker](https://github.com/vanderstark/loki-logging-docker) | Log terpusat (**repo ini**) |
| [hermes-skills-backup](https://github.com/vanderstark/hermes-skills-backup) | Backup semua skill Hermes |