#!/usr/bin/env bash

set -euo pipefail

if [ -S /var/run/docker.sock ]; then
  sudo chown dev:dev /var/run/docker.sock || true
fi

sudo chown -R dev:dev /home/dev

exec /bin/bash
