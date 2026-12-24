#!/usr/bin/env bash
set -euo pipefail
cd "$(dirname "$0")"

prefix=kolgushkin-01
for name in "$prefix-web" "$prefix-db"; do
    if docker container inspect "$name" >/dev/null 2>&1; then
        docker rm -f "$name"
    fi
done

docker build -q --build-arg VERSION=2.0 -t "$prefix/probe:2.0" .
docker volume create "$prefix-data"
docker run -d --name "$prefix-db" \
    -e POSTGRES_PASSWORD=lab -e POSTGRES_DB=lab \
    -v "$prefix-data:/var/lib/postgresql/data" \
    -p 8005:5432 postgres:16-alpine

docker run -d --name "$prefix-web" -p 8003:5001 \
    --add-host host.docker.internal:host-gateway \
    -e DATABASE_URL=postgresql://postgres:lab@host.docker.internal:8005/lab \
    "$prefix/probe:2.0"

SECONDS=0
until curl -fs -m 3 localhost:8003/notes >/dev/null; do
    if (( SECONDS >= 60 )); then
        curl -sS -m 3 localhost:8003/notes
        exit 1
    fi
    sleep 2
done
curl -fsS localhost:8003/notes
