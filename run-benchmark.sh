#!/usr/bin/env bash
set -euo pipefail

export PGPASSWORD="bench_password"
NET="$(docker compose ps -q postgres | xargs docker inspect -f '{{range $k,$v := .NetworkSettings.Networks}}{{$k}}{{end}}')"

echo "=== Versions ==="
docker compose exec -T postgres postgres --version
docker compose exec -T pgbouncer-tx pgbouncer --version | head -n 2

echo "=== Initializing pgbench (scale=20, ~300 MB / 2M rows) ==="
docker run --rm --network "$NET" -e PGPASSWORD="$PGPASSWORD" postgres:17-alpine \
  pgbench -i -s 20 -h postgres -U bench benchdb >/dev/null

run_pgbench() {
  local label="$1"
  local host="$2"
  local port="$3"
  shift 3
  echo ""
  echo ">>> [$label] pgbench $*"
  docker run --rm --network "$NET" -e PGPASSWORD="$PGPASSWORD" postgres:17-alpine \
    pgbench -h "$host" -p "$port" -U bench -d benchdb "$@" 2>&1 || true
}

echo ""
echo "=== TEST 1: Connection Storm (-S -C -c 60 -j 8 -T 15) ==="
run_pgbench "Direct PG17" postgres 5432 -S -C -c 60 -j 8 -T 15
run_pgbench "PgBouncer Tx (pool=20)" pgbouncer-tx 5432 -S -C -c 60 -j 8 -T 15
run_pgbench "PgBouncer Session (pool=20)" pgbouncer-sess 5432 -S -C -c 60 -j 8 -T 15

echo ""
echo "=== TEST 2: Persistent High Concurrency (-S -c 150 -j 8 -T 15) ==="
run_pgbench "Direct PG17 (150 backends)" postgres 5432 -S -c 150 -j 8 -T 15
run_pgbench "PgBouncer Tx (150->20)" pgbouncer-tx 5432 -S -c 150 -j 8 -T 15
run_pgbench "PgBouncer Session (150->20)" pgbouncer-sess 5432 -S -c 150 -j 8 -T 15

echo ""
echo "=== TEST 3: Prepared Statements Trap in Transaction Mode (-S -M prepared -c 40 -j 4 -T 10) ==="
run_pgbench "PgBouncer Tx (max_prepared=0)" pgbouncer-tx-noprep 5432 -S -M prepared -c 40 -j 4 -T 10
run_pgbench "PgBouncer Tx (max_prepared=200)" pgbouncer-tx 5432 -S -M prepared -c 40 -j 4 -T 10
