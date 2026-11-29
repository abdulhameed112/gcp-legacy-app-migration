# Cutover & Rollback Runbook: Legacy Tomcat/MySQL → GCP

## Overview
- **Source:** On-premises / Docker Compose Apache Tomcat 9 + MySQL 8.0 (`orders_db`)
- **Target:** GCP Compute Engine Managed Instance Group behind Global HTTP(S) Load Balancer
- **Target Cutover Window:** 30 minutes (with 10-minute rollback buffer)

## Pre-Cutover Checklist (T - 24 Hours)
- [ ] `terraform apply` completed with zero drift (`terraform plan` shows no pending changes).
- [ ] Managed Instance Group reports healthy instances in `load-balancer` backend service.
- [ ] Cloud Storage backup bucket lifecycle and versioning policies verified.
- [ ] BigQuery `app_analytics.migration_audit` table exists and accepts streaming/load inserts.
- [ ] `ansible/harden-linux.yml` executed against golden image / target hosts.
- [ ] Cloud Monitoring uptime check and alert notification channel tested.
- [ ] Lower DNS TTL for the application hostname to `60s`.
- [ ] Stakeholder sign-off recorded in change ticket.

## Cutover Steps (T - 0)
1. **Enable maintenance mode (T + 0m):** Place a read-only banner or pause inbound writes to the legacy Tomcat app.
2. **Verify drain (T + 2m):** Confirm zero active write transactions on legacy MySQL (`SHOW PROCESSLIST;`).
3. **Final data export & checksum (T + 4m):**
   ```bash
   python3 scripts/migrate_data.py \
     --mysql-host <LEGACY_HOST> \
     --mysql-db orders_db \
     --gcs-bucket <BACKUPS_BUCKET> \
     --bq-dataset <PROJECT_ID>.app_analytics \
     --bq-table migration_audit
   ```
4. **Verify export audit row in BigQuery (T + 8m):**
   ```sql
   SELECT run_id, table_name, row_count, sha256_checksum, status, migrated_at
   FROM `<PROJECT_ID>.app_analytics.migration_audit`
   ORDER BY migrated_at DESC
   LIMIT 5;
   ```
5. **Run smoke tests against GCP Load Balancer IP (T + 10m):**
   ```bash
   python3 scripts/smoke_test.py \
     --target http://<LOAD_BALANCER_IP>/legacy-orders \
     --expected-rows <SOURCE_ROW_COUNT> \
     --requests 20
   ```
6. **Switch DNS / traffic to GCP Load Balancer (T + 15m):** Update A/CNAME record to the Global Load Balancer IP.
7. **Observe Cloud Monitoring for 15 minutes (T + 15m → T + 30m):**
   - HTTP 5xx error rate < 0.5%
   - Health check pass rate = 100%
   - Backend CPU < 70%
   - Uptime check green across all probes

## Go / No-Go Rollback Triggers
Initiate rollback immediately if any of the following occur during the 15-minute observation window:
- Smoke test fails row-count or HTTP 200 parity check.
- HTTP 5xx rate exceeds 2% for 3 consecutive minutes.
- Load Balancer backend health drops below 50% healthy instances.
- Critical data corruption or missing records detected.

## Rollback Steps
1. Revert DNS record back to the legacy application IP/hostname.
2. Disable maintenance mode on legacy Tomcat so writes resume against the original MySQL database.
3. Capture GCP serial console logs, Cloud Monitoring screenshots, and BigQuery audit logs for postmortem.
4. Notify stakeholders in the incident channel and schedule root-cause review before re-attempting cutover.

## Post-Cutover Cleanup (T + 7 Days)
- [ ] Confirm zero traffic hitting legacy Tomcat access logs for 7 consecutive days.
- [ ] Take final cold archive backup of legacy MySQL and store in GCS Archive class.
- [ ] Restore DNS TTL back to `300s` or `3600s`.
- [ ] Decommission legacy host following change-management approval.
