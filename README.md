<h1 align="center">Docker Observability Stack</h1>

<p align="center">
  A self-hosted monitoring and container-management lab built with Docker Compose.
  <br />
  Monitor the Linux host, inspect container resources, visualize metrics, manage Docker, and follow container logs from one stack.
</p>

<p align="center">
  <img alt="Docker Compose" src="https://img.shields.io/badge/Docker%20Compose-v2-2496ED?logo=docker&logoColor=white" />
  <img alt="Prometheus" src="https://img.shields.io/badge/Prometheus-Metrics-E6522C?logo=prometheus&logoColor=white" />
  <img alt="Grafana" src="https://img.shields.io/badge/Grafana-Dashboards-F46800?logo=grafana&logoColor=white" />
  <img alt="Portainer" src="https://img.shields.io/badge/Portainer-Container%20Management-13BEF9?logo=portainer&logoColor=white" />
  <img alt="Dozzle" src="https://img.shields.io/badge/Dozzle-Container%20Logs-5965E0?logo=docker&logoColor=white" />
  <img alt="Platform" src="https://img.shields.io/badge/Platform-Linux-1793D1?logo=linux&logoColor=white" />
  <img alt="License" src="https://img.shields.io/badge/License-MIT-green.svg" />
  <img alt="CI" src="https://github.com/erfanbehzadi/monitoring-stack-project/actions/workflows/ci.yml/badge.svg?branch=main" />
</p>

---

## Automated validation

GitHub Actions validates the Docker Compose model, Prometheus configuration, Nginx configuration, and Grafana dashboard JSON. It also starts the Nginx service through Docker Compose and checks the web page and `stub_status` endpoint. The workflow does not start privileged host-monitoring containers or access the runner's Docker socket through Portainer/Dozzle; those components are intended to run on the actual Linux host.

## Overview

This project combines infrastructure monitoring and Docker operations in a single Docker Compose deployment.

| Area | What it provides | Main tools |
|:---|:---|:---|
| **Host monitoring** | CPU, memory, filesystem, and network metrics | Node Exporter, Prometheus |
| **Container monitoring** | Per-container resource metrics | cAdvisor, Prometheus |
| **Web monitoring** | Nginx connection and request metrics | Nginx, Nginx Prometheus Exporter |
| **Visualization** | Preconfigured dashboards and PromQL queries | Grafana |
| **Container management** | Browser-based Docker administration | Portainer CE |
| **Log inspection** | Live logs from Docker containers | Dozzle |

## Architecture

The stack is split into two operational areas: the **observability pipeline** collects and visualizes metrics, while the **container operations pipeline** provides Docker management and log access.

### 1. Observability pipeline

```mermaid
flowchart TB
    subgraph SOURCES["METRIC SOURCES - LINUX DOCKER HOST"]
        direction LR
        HOST["Linux Host<br/>CPU / Memory / Disk / Network"]
        CONTAINERS["Docker Containers<br/>CPU / Memory / Network / Filesystem"]
        NGINX["Nginx Demo<br/>HTTP :80<br/>stub_status"]

        NODE["Node Exporter<br/>:9100"]
        CADVISOR["cAdvisor<br/>:8080 internal"]
        NGINX_EXPORTER["Nginx Exporter<br/>:9113 internal"]

        HOST --> NODE
        CONTAINERS --> CADVISOR
        NGINX_EXPORTER -->|"polls /stub_status"| NGINX
    end

    PROMETHEUS["Prometheus<br/>:9090<br/>15s scrape interval"]
    GRAFANA["Grafana<br/>:3000<br/>Provisioned dashboard"]

    PROMETHEUS -.->|"scrapes /metrics"| NODE
    PROMETHEUS -.->|"scrapes /metrics"| CADVISOR
    PROMETHEUS -.->|"scrapes /metrics"| NGINX_EXPORTER
    GRAFANA -->|"PromQL queries"| PROMETHEUS

    classDef source fill:#EAF2FF,stroke:#0969DA,color:#24292F,stroke-width:1.5px;
    classDef exporter fill:#F5F0FF,stroke:#8250DF,color:#24292F,stroke-width:1.5px;
    classDef core fill:#EAFBEF,stroke:#1A7F37,color:#24292F,stroke-width:2px;
    classDef ui fill:#FFF8C5,stroke:#BF8700,color:#24292F,stroke-width:1.5px;

    class HOST,CONTAINERS,NGINX source;
    class NODE,CADVISOR,NGINX_EXPORTER exporter;
    class PROMETHEUS core;
    class GRAFANA ui;
```

**How the metrics flow works:**

1. Node Exporter exposes Linux host metrics.
2. cAdvisor exposes resource metrics for running containers.
3. Nginx Exporter reads the Nginx `stub_status` endpoint and exposes Prometheus metrics.
4. Prometheus scrapes all four configured targets every 15 seconds and stores the time series.
5. Grafana queries Prometheus and loads the repository dashboard automatically.

Node Exporter runs with host networking. Prometheus reaches it through `host.docker.internal:9100`, configured with Docker's host-gateway mapping.

### 2. Container operations and log access

```mermaid
flowchart LR
    ADMIN["Administrator<br/>Web Browser"]

    subgraph MANAGEMENT["DOCKER MANAGEMENT"]
        PORTAINER["Portainer CE<br/>HTTPS :9443"]
    end

    subgraph LOGGING["CONTAINER LOGGING"]
        DOZZLE["Dozzle<br/>HTTP :8080"]
        PROXY["Docker Socket Proxy<br/>2375 - internal only"]
    end

    ENGINE[("Docker Engine<br/>/var/run/docker.sock")]

    ADMIN -->|"Manage containers"| PORTAINER
    ADMIN -->|"View live logs"| DOZZLE
    PORTAINER <-->|"Docker API - management access"| ENGINE
    DOZZLE <-->|"Log and event requests"| PROXY
    PROXY <-->|"Restricted Docker API"| ENGINE

    classDef user fill:#F6F8FA,stroke:#57606A,color:#24292F,stroke-width:1.5px;
    classDef management fill:#EAF2FF,stroke:#0969DA,color:#24292F,stroke-width:1.5px;
    classDef logging fill:#F5F0FF,stroke:#8250DF,color:#24292F,stroke-width:1.5px;
    classDef engine fill:#FFF8C5,stroke:#BF8700,color:#24292F,stroke-width:2px;

    class ADMIN user;
    class PORTAINER management;
    class DOZZLE,PROXY logging;
    class ENGINE engine;
```

Portainer uses the Docker socket for administration. Dozzle does **not** mount the Docker socket directly: it connects through a dedicated socket proxy that exposes only the API sections required by the log viewer. The proxy is not published on a host port, and Docker API write operations are disabled with `POST=0`.

## Components and ports

| Component | Role | Access |
|:---|:---|:---|
| Nginx | Demo web server and `stub_status` endpoint | `http://localhost:8088` |
| Nginx Prometheus Exporter | Exposes Nginx metrics to Prometheus | Internal network, `9113` |
| cAdvisor | Container CPU, memory, network, and filesystem metrics | Internal network, `8080` |
| Node Exporter | Linux host metrics | Host TCP `9100` |
| Prometheus | Metrics scraping and time-series storage | `http://localhost:9090` |
| Grafana | Dashboards and visualization | `http://localhost:3000` |
| Portainer CE | Docker container, image, volume, and network management | `https://localhost:9443` |
| Docker Socket Proxy | Restricted Docker API access for Dozzle | Internal network, `2375` |
| Dozzle | Authenticated live container log viewer | `http://localhost:8080` |

All browser interfaces bind to `127.0.0.1` by default. Change `BIND_IP` in `.env` only when remote access is required, and protect the interfaces with firewall rules and a trusted private network or VPN.

## Features

- **Full-stack host monitoring:** Linux CPU, memory, filesystem, and network metrics through Node Exporter.
- **Container-level visibility:** Per-container CPU, memory, network, and filesystem metrics through cAdvisor.
- **Nginx observability:** Request rate and active connection metrics through the Nginx Prometheus Exporter.
- **Automatic Grafana provisioning:** Prometheus is configured as the default data source, and the dashboard is loaded at startup.
- **Docker management UI:** Portainer CE provides browser-based container and resource administration.
- **Centralized container logs:** Dozzle provides an authenticated real-time log viewer.
- **Reduced Docker API exposure:** Dozzle accesses Docker through a dedicated socket proxy with write operations disabled.
- **Persistent storage:** Prometheus, Grafana, Portainer, and Dozzle use named Docker volumes.
- **Pinned image versions:** Service images use explicit versions instead of floating `latest` tags.
- **Safer defaults:** Web interfaces bind to localhost, and Grafana credentials are stored in `.env`.
- **Internal service networking:** Exporters and cAdvisor are not published as host ports.
- **Traffic generation:** A load-test script can generate Nginx requests for dashboard validation.

## Requirements

- A Linux host or Linux virtual machine
- Docker Engine 20.10 or newer
- Docker Compose plugin v2.20 or newer (`docker compose`)
- `curl` for the load-test script fallback
- Optional: Apache Bench (`ab`) for higher-volume HTTP load tests

> **Platform note:** Windows can be used to edit the repository with GitHub Desktop and Visual Studio Code. The stack itself is designed to run on a Linux Docker host. Node Exporter uses Linux host namespaces and filesystem mounts, so Docker Desktop on Windows or macOS is not the validated runtime target. A Linux VM such as Ubuntu Server in VMware is suitable.

## Quick start

Run the following commands on the **Linux Docker host**, from the repository root.

### 1. Clone the repository

```bash
git clone https://github.com/erfanbehzadi/monitoring-stack-project.git
cd monitoring-stack-project
```

### 2. Create the environment file

```bash
cp .env.example .env
chmod 600 .env
```

Edit `.env` and set a unique Grafana password:

```dotenv
BIND_IP=127.0.0.1
NGINX_PORT=8088
GRAFANA_ADMIN_USER=admin
GRAFANA_ADMIN_PASSWORD=replace-this-with-a-long-random-password
```

Do not commit `.env`; it is excluded by `.gitignore`.

### 3. Create the Dozzle login

Create an authenticated Dozzle user before starting the stack. The command prompts for a password and writes a bcrypt hash to `dozzle/users.yml`:

```bash
umask 077
docker run -it --rm amir20/dozzle:v11.6.3 generate admin --name "Admin" > dozzle/users.yml
```

The generated `dozzle/users.yml` is excluded by `.gitignore` and must not be committed.

### 4. Validate and start the stack

```bash
docker compose config --quiet
docker compose pull
docker compose up -d
```

### 5. Check service status

```bash
docker compose ps
```

To follow service logs:

```bash
docker compose logs -f --tail=100
```

## Service access

With the default `.env` configuration:

| Service | URL | Initial access |
|:---|:---|:---|
| Nginx demo | `http://localhost:8088` | No authentication |
| Dozzle | `http://localhost:8080` | Username `admin`; password created in step 3 |
| Grafana | `http://localhost:3000` | Values from `.env` |
| Prometheus | `http://localhost:9090` | No authentication |
| Portainer CE | `https://localhost:9443` | Create the first admin account on initial setup |

Portainer uses HTTPS with a self-signed certificate by default, so the browser may show a certificate warning on first access. The legacy HTTP port `9000` and optional Edge Agent port `8000` are not published.

cAdvisor and Nginx Exporter are intentionally available only on the internal Docker network. Node Exporter listens on TCP `9100` on the Linux host so Prometheus can scrape it through `host.docker.internal`.

## Verify the monitoring pipeline

### 1. Check Prometheus targets

Open `http://localhost:9090/targets`.

These four jobs should show **UP**:

- `prometheus`
- `cadvisor`
- `nginx`
- `node-exporter`

The first scrape may take a short time after startup.

### 2. Check Node Exporter on the Linux host

```bash
curl -fsS http://127.0.0.1:9100/metrics | head
```

If this fails, check whether port `9100` is already in use and verify that the host firewall allows the Prometheus container to reach the host gateway on TCP `9100`.

### 3. Open the Grafana dashboard

Open Grafana and navigate to **Dashboards > Monitoring Stack > Infrastructure & Container Overview**.

The provisioned dashboard includes:

- Host CPU utilization
- Host memory utilization
- Root filesystem usage
- Top containers by CPU
- Top containers by memory
- Nginx requests per second
- Nginx active connections
- Prometheus target health

The Prometheus data source and dashboard are provisioned from repository files. No manual data-source setup is required.

### 4. Generate Nginx traffic

The repository includes a load-test script. Run it from the project root:

```bash
chmod +x scripts/load-test.sh
./scripts/load-test.sh
```

The script reads `NGINX_PORT` from `.env`. It uses Apache Bench (`ab`) when installed and falls back to parallel `curl` requests otherwise. You can also pass a custom base URL:

```bash
./scripts/load-test.sh http://127.0.0.1:8088
```

Then inspect the Nginx panels in Grafana.

## Useful PromQL queries

Run these in the Prometheus UI or in a Grafana panel.

```promql
# Host CPU utilization (%)
100 * (1 - avg(rate(node_cpu_seconds_total{mode="idle"}[5m])))

# Host memory utilization (%)
100 * (1 - node_memory_MemAvailable_bytes / node_memory_MemTotal_bytes)

# Root filesystem usage (%)
100 * (1 - node_filesystem_avail_bytes{mountpoint="/",fstype!~"tmpfs|overlay"} / node_filesystem_size_bytes{mountpoint="/",fstype!~"tmpfs|overlay"})

# Top 10 containers by CPU usage
topk(10, sum by (name) (rate(container_cpu_usage_seconds_total{name!=""}[5m])))

# Top 10 containers by memory usage
topk(10, container_memory_working_set_bytes{name!=""})

# Nginx HTTP requests per second
rate(nginx_http_requests_total[5m])

# Nginx active connections
nginx_connections_active
```

## Project structure

```text
monitoring-stack-project/
|-- .env.example
|-- .gitignore
|-- CHANGELOG-PORTFOLIO.md
|-- docker-compose.yml
|-- LICENSE
|-- MIGRATION.md
|-- README.md
|-- dozzle/
|   \-- .gitkeep
|-- grafana/
|   |-- dashboards/
|   |   \-- infrastructure-overview.json
|   \-- provisioning/
|       |-- dashboards/
|       |   \-- dashboards.yml
|       \-- datasources/
|           \-- prometheus.yml
|-- nginx/
|   |-- html/
|   |   \-- index.html
|   \-- nginx.conf
|-- prometheus/
|   \-- prometheus.yml
\-- scripts/
    \-- load-test.sh
```

## Security considerations and limitations

This is a hands-on learning and portfolio project, not a production-hardened deployment.

- Keep the management interfaces on localhost or a trusted private network. Do not expose them directly to the public internet.
- Portainer has direct Docker socket access and therefore has administrative control over the Docker host. Restrict access to trusted administrators.
- Dozzle uses a restricted socket proxy. The proxy is internal-only and is not published on a host port.
- cAdvisor runs in privileged mode and requires access to host paths to collect container metrics.
- Prometheus and its web interface do not have authentication enabled in this stack.
- Node Exporter listens on host TCP `9100`; protect this port with host firewall rules.
- Use strong credentials and never commit `.env` or `dozzle/users.yml`.
- Review resource limits, TLS termination, authentication, backups, alerting, and network policies before adapting this lab for production.

## Useful operations

```bash
# Stop containers; keep persistent data
docker compose down

# Start the stack again
docker compose up -d

# Restart a single service
docker compose restart grafana

# Follow logs for one service
docker compose logs -f --tail=100 prometheus

# Stop containers and delete all named volumes (destructive)
docker compose down -v
```

## License

This project is distributed under the MIT License. See [LICENSE](LICENSE).

## Author

- **GitHub:** [erfanbehzadi](https://github.com/erfanbehzadi)
- **Docker Hub:** [erfanbehzadii](https://hub.docker.com/u/erfanbehzadii)
