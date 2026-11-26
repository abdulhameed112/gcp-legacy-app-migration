# Legacy Application Migration to Google Cloud Platform (GCP)

End-to-end reference implementation for migrating a legacy **Apache Tomcat + MySQL** Linux workload to a resilient, least-privilege **Google Cloud Platform** architecture using modular **Terraform**, **Ansible**, **Python**, and **GitHub Actions**.

## Architecture

```mermaid
flowchart LR
    subgraph Legacy["Simulated On-Premises (Docker Compose)"]
        TOMCAT["Apache Tomcat 9\n(Java/Maven WAR)"]
        MYSQL["MySQL 8.0\n(orders_db)"]
        TOMCAT --> MYSQL
    end

    subgraph Migration["Migration & Validation Tooling"]
        PY["scripts/migrate_data.py\n(Dump, Checksum, Upload)"]
        ANS["ansible/harden-linux.yml\n(CIS Hardening & Patching)"]
        SMOKE["scripts/smoke_test.py\n(HTTP, Latency & Parity)"]
    end

    subgraph GCP["Google Cloud Platform (Terraform)"]
        GLB["Global HTTP(S) Load Balancer\n+ Health Checks"]
        subgraph VPC["Custom VPC (Private Subnets + Cloud NAT)"]
            MIG["Compute Engine MIG\n(Autoscaling, Debian/RHEL)"]
        end
        GCS["Cloud Storage (GCS)\nBackups & Artifacts"]
        BQ["BigQuery\nApp & Migration Audit Logs"]
        IAM["Least-Privilege IAM\nCustom Role & Service Account"]
        MON["Cloud Monitoring\nUptime, Dashboard & Alerts"]
    end

    Legacy --> PY
    PY --> GCS
    PY --> BQ
    ANS --> MIG
    GLB --> MIG
    MIG --> GCS
    MIG --> MON
    IAM -.-> MIG
    IAM -.-> GCS
    IAM -.-> BQ
    SMOKE --> GLB
```

## Key GCP Services & Repo Mapping

| GCP Service | Module / Path | Purpose |
| :--- | :--- | :--- |
| **VPC & Networking** | `terraform/modules/vpc` | Custom VPC, private subnet, Cloud Router + Cloud NAT, IAP-only SSH & LB health-check firewalls |
| **IAM** | `terraform/modules/iam` | Dedicated VM service account, custom least-privilege role, scoped Storage/BigQuery/Logging bindings |
| **Compute Engine** | `terraform/modules/compute` | Instance template, Managed Instance Group (MIG), autoscaler, hardened startup script |
| **Cloud Load Balancing** | `terraform/modules/load-balancer` | Global external HTTP Load Balancer, URL map, backend service, `/health` probe |
| **Cloud Storage** | `terraform/modules/storage` | Versioned backup & artifact buckets with uniform bucket-level access and lifecycle rules |
| **BigQuery** | `terraform/modules/bigquery` | `app_analytics` dataset with partitioned tables for app logs and migration audit events |
| **Cloud Monitoring** | `terraform/modules/monitoring` | Uptime check, Golden Signals dashboard, and high-latency/error-rate alert policy |

## Repository Layout

```text
gcp-legacy-app-migration/
├── README.md
├── Makefile
├── docs/
│   ├── cutover-runbook.md          # Step-by-step cutover & rollback checklist
│   └── validation-report.md        # Smoke test, latency & checksum parity report
├── legacy-app/                     # Simulated on-prem Apache Tomcat + MySQL source
│   ├── docker-compose.yml
│   ├── mysql/init.sql
│   └── app/                        # Java/Maven WAR (health + orders API)
├── terraform/
│   ├── versions.tf
│   ├── main.tf
│   ├── variables.tf
│   ├── outputs.tf
│   ├── terraform.tfvars.example
│   └── modules/
│       ├── vpc/
│       ├── iam/
│       ├── compute/
│       ├── load-balancer/
│       ├── storage/
│       ├── bigquery/
│       └── monitoring/
├── ansible/
│   ├── inventory.ini.example
│   └── harden-linux.yml            # Patching, SSH hardening, firewall, backup cron
├── scripts/
│   ├── requirements.txt
│   ├── migrate_data.py             # DB/file export, SHA-256 checksum, GCS + BigQuery upload
│   └── smoke_test.py               # Endpoint checks, p95 latency, row-count parity
└── .github/workflows/
    └── terraform-ci.yml            # terraform fmt, validate, tflint, checkov
```

## Quick Start

### 1. Run the simulated legacy source locally
```bash
docker compose -f legacy-app/docker-compose.yml up -d --build
curl http://localhost:8080/legacy-orders/health
curl http://localhost:8080/legacy-orders/orders
```

### 2. Provision GCP infrastructure with Terraform
```bash
cd terraform
cp terraform.tfvars.example terraform.tfvars
# Update project_id, alert_notification_email, and region in terraform.tfvars

terraform init
terraform plan
terraform apply
```

> **Remote State (Production):** Create a GCS bucket with versioning enabled and configure a `backend "gcs"` block in `terraform/versions.tf`.

### 3. Harden Compute Engine nodes with Ansible
```bash
cp ansible/inventory.ini.example ansible/inventory.ini
# Add target hosts (use IAP SSH tunnel or bastion IP)
ansible-playbook -i ansible/inventory.ini ansible/harden-linux.yml
```

### 4. Export legacy data to Cloud Storage & audit in BigQuery
```bash
pip install -r scripts/requirements.txt

# Dry-run locally (no GCP credentials required)
python3 scripts/migrate_data.py --dry-run

# Live run to GCS + BigQuery
python3 scripts/migrate_data.py \
  --gcs-bucket YOUR_BACKUPS_BUCKET \
  --bq-dataset YOUR_PROJECT_ID.app_analytics \
  --bq-table migration_audit
```

### 5. Run post-migration smoke tests & latency checks
```bash
LB_IP=$(terraform -chdir=terraform output -raw load_balancer_ip)
python3 scripts/smoke_test.py \
  --target "http://${LB_IP}/legacy-orders" \
  --expected-rows 5 \
  --requests 20 \
  --report docs/validation-report.md
```

### 6. Clean up (avoid ongoing charges)
```bash
terraform -chdir=terraform destroy
docker compose -f legacy-app/docker-compose.yml down -v
```

## Measured Results (Baseline Template)

Update these numbers after running your live GCP deployment:

| Metric | Legacy Baseline | Target GCP (Measured) |
| :--- | :--- | :--- |
| Environment provisioning | Manual (~45 min est.) | *Run `time terraform apply` and record* |
| Cutover downtime window | Planned freeze | *Record from `docs/cutover-runbook.md`* |
| Data parity (row count / SHA-256) | 5 / 5 sample rows | *Record from `scripts/migrate_data.py`* |
| Health check p95 latency | Localhost baseline | *Record from `scripts/smoke_test.py`* |

## Author

**Abdul Hameed Ansari Mohammed** — Principal Site Reliability Engineer | Cloud DevOps Engineer  
[LinkedIn](https://www.linkedin.com/in/abdul-m-b46016134) · Atlanta, GA
