#!/bin/bash
set -e

cd /home/container || exit 1

export INTERNAL_IP="$(ip route get 1 2>/dev/null | awk '{print $(NF-2);exit}' || echo 127.0.0.1)"
export TZ="${TZ:-Europe/Berlin}"
export HOME=/home/container
export XDG_CONFIG_HOME=/home/container/.config
export XDG_CACHE_HOME=/home/container/.cache

if [ -n "${STARTUP:-}" ]; then
  MODIFIED_STARTUP="$(printf '%s' "${STARTUP}" | sed -e 's/{{/${/g' -e 's/}}/}/g')"
  echo "[entrypoint] Dang khoi chay: ${MODIFIED_STARTUP}"
  eval "exec ${MODIFIED_STARTUP}"
else
  exec /usr/local/bin/start-docker.sh
fi
