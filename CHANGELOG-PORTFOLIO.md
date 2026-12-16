# Portfolio upgrade notes

This bundle is a proposed replacement for the existing repository's main Compose and README files.

## Main improvements

- Added Portainer CE for Docker resource management.
- Added Dozzle for live container log viewing, protected by simple authentication.
- Added Node Exporter for Linux host-level metrics.
- Added a dedicated Docker Socket Proxy network for Dozzle, with write methods disabled and only the required API sections enabled.
- Kept cAdvisor for container-level resource metrics.
- Resolved the existing cAdvisor/Dozzle host-port collision by keeping cAdvisor internal-only.
- Kept cAdvisor and Nginx Exporter internal-only; Prometheus UI is published only on the configured bind address.
- Added a localhost-only default bind address for published web interfaces.
- Moved Grafana's initial password to `.env` and added `.gitignore` protection.
- Pinned service image versions.
- Added automatic Grafana dashboard provisioning and a starter infrastructure/container dashboard.
- Added updated service documentation, architecture, validation, operations, and security notes.
