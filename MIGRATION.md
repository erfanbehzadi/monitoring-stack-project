# Migration Guide: Monitoring Stack v2

This guide explains how to replace the repository contents with version 2.

## 1. Back Up the Existing Repository

Before replacing files, make sure your current work is committed or copied to a backup location.

## 2. Copy the Version 2 Files

Copy the contents of this package into the root of your cloned `monitoring-stack-project` repository. Merge the folders and replace files with matching names. Do not copy the parent `monitoring-stack-project-v2` folder itself into the repository.

The main files added or replaced are:

- `docker-compose.yml`
- `README.md`
- `.env.example`
- `.gitignore`
- `CHANGELOG-PORTFOLIO.md`
- `prometheus/prometheus.yml`
- `grafana/dashboards/infrastructure-overview.json`
- `grafana/provisioning/datasources/prometheus.yml`
- `grafana/provisioning/dashboards/dashboards.yml`
- `nginx/nginx.conf`
- `nginx/html/index.html`
- `scripts/load-test.sh`
- `dozzle/.gitkeep`

`MIGRATION.md` is an additional English-language migration reference.

## 3. Keep Local Secrets Out of Git

Create `.env` from `.env.example` on the Linux Docker host. Set a strong Grafana password. The `.env` file is ignored by Git.

Generate the Dozzle user file on the Linux Docker host by following the README. The generated `dozzle/users.yml` file is also ignored by Git. Never commit passwords, password hashes, or other local secrets.

## 4. Validate and Start on Linux

This project is designed for a Linux host running Docker Engine and Docker Compose v2. Use the commands in the README to validate the Compose configuration, pull images, start the services, and verify Prometheus targets.

Windows can be used to edit the repository and manage GitHub changes. For reliable host-level metrics, run the stack on a Linux VM or Linux server rather than treating Docker Desktop on Windows as the target monitoring host.

## 5. Review and Commit

Review the changed files in GitHub Desktop or with `git status` and `git diff`. Confirm that `.env` and `dozzle/users.yml` are not staged. Then commit and push the changes to your GitHub repository.
