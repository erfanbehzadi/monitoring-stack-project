#!/usr/bin/env bash
set -Eeuo pipefail

# Usage: ./scripts/load-test.sh [BASE_URL]
# Reads NGINX_PORT from .env when BASE_URL is not supplied.

if [[ -n "${1:-}" ]]; then
  BASE_URL="${1%/}"
else
  NGINX_PORT_FROM_ENV="$(awk -F= '/^[[:space:]]*NGINX_PORT[[:space:]]*=/{gsub(/[[:space:]\"\047]/, "", $2); print $2; exit}' .env 2>/dev/null || true)"
  NGINX_PORT="${NGINX_PORT:-${NGINX_PORT_FROM_ENV:-8088}}"
  BASE_URL="http://127.0.0.1:${NGINX_PORT}"
fi

if ! command -v curl >/dev/null 2>&1; then
  echo "Error: curl is required." >&2
  exit 1
fi

if ! curl --silent --show-error --fail "${BASE_URL}/" >/dev/null; then
  echo "Error: Nginx is not reachable at ${BASE_URL}/" >&2
  exit 1
fi

echo "Generating HTTP traffic against ${BASE_URL}"

if command -v ab >/dev/null 2>&1; then
  echo "Test 1: 200 requests, concurrency 50"
  ab -n 200 -c 50 "${BASE_URL}/"

  echo "Test 2: 1000 requests, concurrency 100"
  ab -n 1000 -c 100 "${BASE_URL}/"
else
  echo "Apache Bench (ab) is not installed; using curl instead."
  for batch in 1 2; do
    if [[ "$batch" == "1" ]]; then
      request_count=200
    else
      request_count=300
    fi

    for ((i = 1; i <= request_count; i++)); do
      curl --silent --output /dev/null "${BASE_URL}/" &
      if (( i % 25 == 0 )); then
        wait
      fi
    done
    wait
  done
fi

echo "Load test completed. Check the Nginx panels in Grafana."
