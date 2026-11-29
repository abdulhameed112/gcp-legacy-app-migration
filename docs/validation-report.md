# Post-Migration Validation Report

> This file is automatically updated when you run `python3 scripts/smoke_test.py --report docs/validation-report.md`.  
> Replace the sample baseline below with your live GCP run output before publishing your portfolio screenshot.

## Run Summary

| Field | Value |
| :--- | :--- |
| Target Endpoint | `http://localhost:8080/legacy-orders` (sample local baseline) |
| Migration Run ID | *Populated by `scripts/migrate_data.py`* |
| Overall Status | Pending live GCP run |

## Functional & Data Parity Checks

| Check | Expected | Observed | Status |
| :--- | :--- | :--- | :--- |
| `GET /health` | HTTP `200`, `status: UP` | *Run `smoke_test.py`* | PENDING |
| `GET /orders` | HTTP `200`, JSON array | *Run `smoke_test.py`* | PENDING |
| Row-count parity | Match source MySQL `orders` count (`5` seed rows) | *Run `smoke_test.py`* | PENDING |
| SHA-256 export checksum | Source export == GCS object metadata | *Run `migrate_data.py`* | PENDING |

## Latency Benchmarks

| Metric | Value | Threshold |
| :--- | :--- | :--- |
| Min latency | *Run `smoke_test.py`* | — |
| Avg latency | *Run `smoke_test.py`* | < 200 ms |
| p95 latency | *Run `smoke_test.py`* | < 350 ms |
| Error rate | *Run `smoke_test.py`* | 0.0% |
