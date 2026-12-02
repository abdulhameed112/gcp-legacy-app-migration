#!/usr/bin/env python3
"""Export legacy orders data, compute SHA-256 checksum, upload to GCS, and audit in BigQuery."""

import argparse
import csv
import hashlib
import json
import os
import uuid
from datetime import datetime, timezone
from pathlib import Path
from typing import Dict, List


SAMPLE_ORDERS = [
    {"id": 1, "order_ref": "ORD-1001", "customer_name": "Acme Logistics", "amount": 1245.50, "status": "SETTLED"},
    {"id": 2, "order_ref": "ORD-1002", "customer_name": "Northwind Freight", "amount": 890.00, "status": "PENDING"},
    {"id": 3, "order_ref": "ORD-1003", "customer_name": "Summit Payments", "amount": 4320.75, "status": "SETTLED"},
    {"id": 4, "order_ref": "ORD-1004", "customer_name": "BlueRidge Energy", "amount": 615.20, "status": "PROCESSING"},
    {"id": 5, "order_ref": "ORD-1005", "customer_name": "Harbor Retail", "amount": 2100.00, "status": "SETTLED"},
]


def fetch_rows_from_api(api_url: str) -> List[Dict]:
    import requests

    resp = requests.get(api_url, timeout=10)
    resp.raise_for_status()
    return resp.json()


def write_csv_export(rows: List[Dict], output_path: Path) -> str:
    output_path.parent.mkdir(parents=True, exist_ok=True)
    fieldnames = ["id", "order_ref", "customer_name", "amount", "status"]
    with output_path.open("w", newline="", encoding="utf-8") as fh:
        writer = csv.DictWriter(fh, fieldnames=fieldnames)
        writer.writeheader()
        for row in rows:
            writer.writerow({k: row.get(k) for k in fieldnames})

    digest = hashlib.sha256(output_path.read_bytes()).hexdigest()
    return digest


def upload_to_gcs(local_path: Path, bucket_name: str, blob_name: str, checksum: str) -> str:
    from google.cloud import storage

    client = storage.Client()
    bucket = client.bucket(bucket_name)
    blob = bucket.blob(blob_name)
    blob.metadata = {"sha256_checksum": checksum}
    blob.upload_from_filename(str(local_path))
    return f"gs://{bucket_name}/{blob_name}"


def insert_bigquery_audit(dataset_table: str, record: Dict) -> None:
    from google.cloud import bigquery

    client = bigquery.Client()
    errors = client.insert_rows_json(dataset_table, [record])
    if errors:
        raise RuntimeError(f"BigQuery insert errors: {errors}")


def main() -> None:
    parser = argparse.ArgumentParser(description="Migrate legacy orders export to GCS and audit in BigQuery.")
    parser.add_argument("--api-url", default="", help="Optional HTTP endpoint to fetch live orders JSON (defaults to built-in seed data in --dry-run).")
    parser.add_argument("--output-dir", default="exports", help="Local directory for staged CSV export.")
    parser.add_argument("--table-name", default="orders", help="Logical table name for audit log.")
    parser.add_argument("--gcs-bucket", default="", help="Target GCS backups bucket name.")
    parser.add_argument("--bq-dataset", default="", help="Target BigQuery project.dataset.")
    parser.add_argument("--bq-table", default="migration_audit", help="Target BigQuery audit table.")
    parser.add_argument("--dry-run", action="store_true", help="Run export and checksum locally without calling GCP APIs.")
    args = parser.parse_args()

    run_id = str(uuid.uuid4())
    timestamp = datetime.now(timezone.utc).isoformat()
    rows = fetch_rows_from_api(args.api_url) if args.api_url else SAMPLE_ORDERS

    export_file = Path(args.output_dir) / f"{args.table_name}-{run_id[:8]}.csv"
    checksum = write_csv_export(rows, export_file)

    if args.dry_run or not args.gcs_bucket:
        gcs_uri = f"local://{export_file}"
        status = "DRY_RUN_OK"
    else:
        blob_name = f"migrations/{args.table_name}/{export_file.name}"
        gcs_uri = upload_to_gcs(export_file, args.gcs_bucket, blob_name, checksum)
        status = "UPLOADED"

    audit_record = {
        "run_id": run_id,
        "table_name": args.table_name,
        "row_count": len(rows),
        "sha256_checksum": checksum,
        "gcs_uri": gcs_uri,
        "status": status,
        "migrated_at": timestamp,
    }

    if not args.dry_run and args.bq_dataset:
        dataset_table = f"{args.bq_dataset}.{args.bq_table}"
        insert_bigquery_audit(dataset_table, audit_record)
        audit_record["status"] = "VERIFIED_IN_BQ"

    print(json.dumps(audit_record, indent=2))


if __name__ == "__main__":
    main()
