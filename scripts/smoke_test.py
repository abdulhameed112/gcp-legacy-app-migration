#!/usr/bin/env python3
"""Post-migration smoke tests: HTTP health check, orders parity, and latency percentile benchmarks."""

import argparse
import math
import sys
import time
from pathlib import Path
from typing import List

import requests


def percentile(values: List[float], pct: float) -> float:
    if not values:
        return 0.0
    ordered = sorted(values)
    index = min(len(ordered) - 1, max(0, math.ceil((pct / 100.0) * len(ordered)) - 1))
    return ordered[index]


def write_report(report_path: Path, target: str, health_ok: bool, row_count: int, expected: int, latencies: List[float], errors: int) -> None:
    avg_ms = sum(latencies) / len(latencies) if latencies else 0.0
    p95_ms = percentile(latencies, 95)
    min_ms = min(latencies) if latencies else 0.0
    total = len(latencies) + errors
    err_rate = (errors / total * 100.0) if total else 0.0
    parity_ok = row_count == expected
    overall = "PASS" if (health_ok and parity_ok and errors == 0) else "FAIL"

    content = f"""# Post-Migration Validation Report

## Run Summary

| Field | Value |
| :--- | :--- |
| Target Endpoint | `{target}` |
| Overall Status | **{overall}** |

## Functional & Data Parity Checks

| Check | Expected | Observed | Status |
| :--- | :--- | :--- | :--- |
| `GET /health` | HTTP `200`, `status: UP` | `{"OK" if health_ok else "FAILED"}` | {"PASS" if health_ok else "FAIL"} |
| Row-count parity (`/orders`) | `{expected}` | `{row_count}` | {"PASS" if parity_ok else "FAIL"} |

## Latency Benchmarks ({total} requests)

| Metric | Value | Threshold |
| :--- | :--- | :--- |
| Min latency | `{min_ms:.1f} ms` | — |
| Avg latency | `{avg_ms:.1f} ms` | < 200 ms |
| p95 latency | `{p95_ms:.1f} ms` | < 350 ms |
| Error rate | `{err_rate:.1f}%` | 0.0% |
"""
    report_path.parent.mkdir(parents=True, exist_ok=True)
    report_path.write_text(content, encoding="utf-8")


def main() -> None:
    parser = argparse.ArgumentParser(description="Verify migrated endpoint health, data parity, and latency.")
    parser.add_argument("--target", required=True, help="Base URL (e.g. http://34.x.x.x/legacy-orders)")
    parser.add_argument("--expected-rows", type=int, default=5, help="Expected number of rows returned by /orders")
    parser.add_argument("--requests", type=int, default=20, help="Number of /health requests for latency benchmark")
    parser.add_argument("--report", default="", help="Optional Markdown file path to write validation report.")
    args = parser.parse_args()

    base = args.target.rstrip("/")
    health_ok = False
    latencies: List[float] = []
    errors = 0

    for _ in range(args.requests):
        start = time.perf_counter()
        try:
            resp = requests.get(f"{base}/health", timeout=5)
            elapsed_ms = (time.perf_counter() - start) * 1000.0
            if resp.status_code == 200 and resp.json().get("status") == "UP":
                health_ok = True
                latencies.append(elapsed_ms)
            else:
                errors += 1
        except Exception:
            errors += 1

    row_count = -1
    try:
        orders_resp = requests.get(f"{base}/orders", timeout=5)
        orders_resp.raise_for_status()
        payload = orders_resp.json()
        row_count = len(payload) if isinstance(payload, list) else -1
    except Exception as exc:
        print(f"ERROR fetching /orders: {exc}", file=sys.stderr)

    print(f"Target:        {base}")
    print(f"Health OK:     {health_ok} ({len(latencies)}/{args.requests} succeeded)")
    print(f"Orders rows:   {row_count} (expected {args.expected_rows})")
    if latencies:
        print(f"Latency (ms):  min={min(latencies):.1f}  avg={sum(latencies)/len(latencies):.1f}  p95={percentile(latencies, 95):.1f}")

    if args.report:
        write_report(Path(args.report), base, health_ok, row_count, args.expected_rows, latencies, errors)
        print(f"Report saved:  {args.report}")

    if not (health_ok and row_count == args.expected_rows and errors == 0):
        sys.exit(1)


if __name__ == "__main__":
    main()
