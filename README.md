# PostgreSQL Connection Pooling Benchmark (`PgBouncer 1.26.1` vs Direct `PostgreSQL 17.12`)

Reproducible Docker Compose + `pgbench` harness used for the **Postgres in Production (Part 3): Connection Pooling** guide on [alekseialeinikov.com](https://www.alekseialeinikov.com/en/blog/topics/data/postgresql-connection-pooling-pgbouncer-pgpool-odyssey).

## What It Tests

1. **Connection Storm (`-S -C -c 60 -j 8 -T 15`)** — New TCP + `SCRAM-SHA-256` handshake per transaction across Direct PG17, PgBouncer Transaction (`pool=20`), and PgBouncer Session (`pool=20`).
2. **Persistent High Concurrency (`-S -c 150 -j 8 -T 15`)** — 150 concurrent clients multiplexed onto 20 PostgreSQL backend processes vs 150 direct backends.
3. **Prepared Statements Trap in Transaction Mode (`-S -M prepared -c 40 -j 4 -T 10`)** — Demonstrates `ERROR: prepared statement "P_0" already exists / does not exist` with `max_prepared_statements=0` vs protocol-level tracking (`max_prepared_statements=200`).

## Run Locally

```bash
docker compose up -d --wait
./run-benchmark.sh
docker compose down -v
```
