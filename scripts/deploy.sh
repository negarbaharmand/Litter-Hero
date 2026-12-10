#!/usr/bin/env sh
# Redeploy the latest code on the server. Run from the repository root:
#   ./scripts/deploy.sh
set -eu

COMPOSE="docker compose -f docker-compose.prod.yml"

echo "==> Pulling latest code"
git pull --ff-only

echo "==> Building images and restarting changed containers"
$COMPOSE up -d --build

echo "==> Removing old, unused images"
docker image prune -f

echo "==> Status"
$COMPOSE ps
