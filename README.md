# NextOps Industrial — Azure Hub-and-Spoke Landing Zone

Enterprise-grade Azure infrastructure for deploying the **NextOps Industrial** platform:
- **Frontend Dashboard** (React + Nginx on port 80)
- **Telemetry Ingestion Service** (FastAPI on port 8000)
- **Telemetry Query Service** (FastAPI on port 8001)
- **PostgreSQL Database** (self-managed IaaS on port 5432)
- **RabbitMQ Messaging** (self-managed IaaS on port 5672)

**Architecture Pattern:** Enterprise Hub-and-Spoke Landing Zone  
**Framework Alignment:** Microsoft Azure Well-Architected Framework  
**Primary Region:** Sweden Central (`swedencentral`)  
**OS:** Ubuntu Linux LTS  
**Terraform:** `>= 1.17.0, < 2.0.0`  
**AzureRM Provider:** `~> 5.16.0` (locked in `.terraform.lock.hcl`)  
**Credentials:** Centralized under `scripts/credentials.auto.tfvars` (runtime via `scripts/set-credentials.ps1`)

---

> **Status:** `terraform validate` passes with zero errors, zero warnings. `terraform apply` has **never** been run — no billable Azure resources have been created. Review the [NextOps Application Deployment Guide](#nextops-application-deployment-guide) before applying.

---

## Table of Contents

1. [Application Architecture Overview](#application-architecture-overview)
2. [Mermaid Architecture Diagram](#mermaid-architecture-diagram)
3. [Network Security Groups (NSG) — Application Ports](#network-security-groups-nsg---application-ports)
4. [Cloud-Init Runtime Installation](#cloud-init-runtime-installation)
5. [Centralized Credentials](#centralized-credentials)
6. [NextOps Application Deployment Guide](#nextops-application-deployment-guide)
7. [Network Architecture: Hub-and-Spoke](#network-architecture-hub-and-spoke)
8. [Subnet CIDR Allocation](#subnet-cidr-allocation)
9. [UDR / Route Tables (Forced Tunneling)](#udr--route-tables-forced-tunneling)
10. [Azure Well-Architected Framework Alignment](#azure-well-architected-framework-alignment)
11. [Repository Structure & Module Catalog](#repository-structure--module-catalog)
12. [Variable Conventions & FinOps Tagging](#variable-conventions--finops-tagging)
13. [Security & Compliance Controls](#security--compliance-controls)
14. [13-Stage CI/CD Pipeline](#13-stage-cicd-pipeline)
15. [Terraform Deployment Runbook](#terraform-deployment-runbook)
16. [Validation Status & Phase Tracker](#validation-status--phase-tracker)
17. [Known Limitations & Roadmap](#known-limitations--roadmap)

---

## 1. Application Architecture Overview

The NextOps Industrial platform is deployed as an **IaaS-first Hub-and-Spoke Landing Zone** on Azure.

| Tier | Component | Technology | Port | Subnet | Public IP |
|------|-----------|------------|------|--------|-----------|
| Edge | Application Gateway WAF_v2 | HTTPS 443 | 443 | snet-hub-agw | Yes (Standard) |
| Edge | Azure Bastion | HTTPS 443 | 443 | AzureBastionSubnet | Yes (Standard) |
| Edge | Azure Firewall | TCP 443 | 443 | AzureFirewallSubnet | Yes (Standard) |
| Frontend | NextOps Dashboard | React + Nginx | 80 | snet-frontend | No |
| Backend | Telemetry Ingestion | FastAPI + uvicorn | 8000 | snet-backend | No |
| Backend | Telemetry Query | FastAPI + uvicorn | 8001 | snet-backend | No |
| Data | PostgreSQL | Self-managed IaaS | 5432 | snet-database | No |
| Messaging | RabbitMQ | Self-managed IaaS | 5672 | snet-messaging | No |
| Security | Key Vault | RBAC, purge protection, private access | 443 | snet-private-endpoint | No |
| Storage | Blob Storage | Private endpoint only | 443 | snet-private-endpoint | No |

### Security Principles
- **No public IPs on any VM, database, or messaging tier.** Only AGW, Bastion, and Firewall have public IPs.
- **SSH never exposed publicly.** Azure Bastion is the only administration path (port 22 from `AzureCloud` service tag only).
- **Forced tunneling:** UDR `0.0.0.0/0` → Hub Azure Firewall private IP for all spoke subnets.
- **Bidirectional VNet peering:** Hub ↔ Spoke.
- **Key Vault:** RBAC authorization, purge protection, private network access.
- **Managed Identity:** VM → Key Vault / Storage access.

---

## 2. Mermaid Architecture Diagram

```mermaid
flowchart TB
    %% ============================================================
    %% EXTERNAL / EDGE
    %% ============================================================
    subgraph EXT ["EXTERNAL / EDGE"]
        direction TB
        User((User / Browser)):::user
        DNS[Public DNS / your-app.example.com]:::dns
        AGW[Application Gateway WAF_v2<br/>Public IP: Static Standard<br/>HTTPS 443 + OWASP 3.2<br/>Zones: 1,2,3]:::agw
        BASTION_PUB[Azure Bastion<br/>Public IP<br/>HTTPS 443]:::bastion
    end

    %% ============================================================
    %% HUB VNET (10.0.0.0/16) — SWEDEN CENTRAL
    %% ============================================================
    subgraph HUB ["HUB VNET (10.0.0.0/16) — Shared Platform (swedencentral)"]
        direction TB
        subgraph HUB_SUBNETS ["Hub Subnets"]
            direction LR
            AGW_SUB[snet-hub-agw<br/>10.0.3.0/24]:::subnet_hub
            FW_SUB[AzureFirewallSubnet<br/>10.0.1.0/24]:::subnet_hub
            BASTION_SUB[AzureBastionSubnet<br/>10.0.2.0/24]:::subnet_hub
        end
        AGW_HUB[Application Gateway WAF_v2<br/>TLS Termination<br/>Path Routing]:::agw
        FW_HUB[Azure Firewall<br/>Standard SKU<br/>Forced Tunnel Egress]:::firewall
        BASTION[Azure Bastion<br/>Standard SKU<br/>Zones 1,2,3<br/>No Public SSH]:::bastion
        PDNS[Private DNS Zones<br/>privatelink.vaultcore.azure.net<br/>privatelink.blob.core.windows.net]:::dns
    end

    %% ============================================================
    %% SPOKE VNET (10.10.0.0/16) — SWEDEN CENTRAL
    %% ============================================================
    subgraph SPOKE ["SPOKE VNET (10.10.0.0/16) — Application Workload (swedencentral)"]
        direction TB
        subgraph SPOKE_SUBNETS ["Spoke Subnets"]
            direction LR
            FE_SUB[snet-frontend<br/>10.10.1.0/24]:::subnet_spoke
            BE_SUB[snet-backend<br/>10.10.2.0/24]:::subnet_spoke
            DB_SUB[snet-database<br/>10.10.3.0/24]:::subnet_spoke
            MQ_SUB[snet-messaging<br/>10.10.4.0/24]:::subnet_spoke
            PE_SUB[snet-private-endpoint<br/>10.10.5.0/24]:::subnet_spoke
        end
        FE_VM[Frontend VM<br/>Ubuntu LTS + Nginx<br/>React Build<br/>TCP 80<br/>Private IP]:::vm
        BE_VM[Backend VM<br/>Ubuntu LTS + FastAPI<br/>Ingestion 8000 / Query 8001<br/>Private IP]:::vm
        PG_VM[PostgreSQL VM<br/>Ubuntu LTS<br/>TCP 5432<br/>Managed Disk]:::vm_db
        MQ_VM[RabbitMQ VM<br/>Ubuntu LTS<br/>TCP 5672 / 15672<br/>Managed Disk]:::vm_mq
        PE[Private Endpoints<br/>Key Vault + Storage<br/>Private DNS Resolution]:::pe
    end

    %% ============================================================
    %% PLATFORM GOVERNANCE & SECURITY
    %% ============================================================
    subgraph GOV ["PLATFORM GOVERNANCE & SECURITY"]
        direction TB
        KV[Azure Key Vault<br/>RBAC + Purge Protection<br/>Private Network Access]:::kv
        MI[Managed Identity<br/>VM → Key Vault / Storage]:::mi
        LA[Log Analytics Workspace<br/>30-Day Retention]:::mon
        AI[Application Insights<br/>90-Day Retention]:::mon
        RSV[Recovery Services Vault<br/>GRS Replication<br/>RPO 24h / RTO 4h]:::backup
    end

    %% ============================================================
    %% EDGE FLOWS
    %% ============================================================
    User -->|HTTPS 443| DNS
    DNS -->|Resolve| AGW_HUB
    BASTION_PUB -.->|Admin| BASTION

    %% ============================================================
    %% HUB INTERNAL
    %% ============================================================
    AGW_HUB -->|HTTP 80| AGW_SUB
    AGW_SUB -->|HTTP 80 / 443| FE_SUB
    FW_SUB -->|TCP 443| FW_HUB
    BASTION_SUB -->|HTTPS 443| BASTION

    %% ============================================================
    %% HUB → SPOKE PEERING
    %% ============================================================
    HUB_SUBNETS -.->|Bidirectional Peering| SPOKE_SUBNETS

    %% ============================================================
    %% SPOKE APPLICATION FLOW — NEXT OPS INDUSTRIAL
    %% ============================================================
    FE_SUB -->|TCP 80| FE_VM
    FE_VM -->|HTTP 8000 / 8001| BE_SUB
    BE_VM -->|TCP 5432| DB_SUB
    BE_VM -->|TCP 5672 / 15672| MQ_SUB
    BE_VM -->|HTTPS 443| PE_SUB

    %% ============================================================
    %% DATA & STORAGE
    %% ============================================================
    DB_SUB --> PG_VM
    MQ_SUB --> MQ_VM
    PE_SUB --> PE
    PE -.->|Private DNS| PDNS

    %% ============================================================
    %% SECURITY & MANAGEMENT
    %% ============================================================
    FE_VM -.->|Managed Identity| KV
    BE_VM -.->|Managed Identity| KV
    FE_VM -.->|Logs & Metrics| LA
    BE_VM -.->|Logs & Metrics| LA
    FE_VM -.->|App Metrics| AI
    BE_VM -.->|App Metrics| AI
    FE_VM -.->|Backup| RSV
    BE_VM -.->|Backup| RSV
    PG_VM -.->|Backup| RSV
    MQ_VM -.->|Backup| RSV

    %% ============================================================
    %% ADMIN FLOW (BASTION ONLY)
    %% ============================================================
    Admin((Administrator)):::admin
    Admin -->|HTTPS 443| BASTION
    BASTION -->|SSH 22 (Private IP)| FE_VM
    BASTION -->|SSH 22 (Private IP)| BE_VM
    BASTION -->|SSH 22 (Private IP)| PG_VM
    BASTION -->|SSH 22 (Private IP)| MQ_VM

    %% ============================================================
    %% EGRESS (FORCED TUNNEL)
    %% ============================================================
    FE_VM -.->|0.0.0.0/0| UDR[UDR: 0.0.0.0/0 → Firewall]:::udr
    BE_VM -.->|0.0.0.0/0| UDR
    PG_VM -.->|0.0.0.0/0| UDR
    MQ_VM -.->|0.0.0.0/0| UDR
    UDR -->|VirtualAppliance| FW_HUB
    FW_HUB -->|Egress| Internet[(Internet / Azure Services)]:::internet

    %% ============================================================
    %% STYLING
    %% ============================================================
    classDef user fill:#e1f5fe,stroke:#01579b,stroke-width:2px
    classDef dns fill:#fff3e0,stroke:#e65100,stroke-width:2px
    classDef agw fill:#ffebee,stroke:#b71c1c,stroke-width:2px
    classDef bastion fill:#e0f7fa,stroke:#006064,stroke-width:2px
    classDef subnet_hub fill:#e8f5e9,stroke:#1b5e20,stroke-width:2px
    classDef subnet_spoke fill:#fff8e1,stroke:#f57f17,stroke-width:2px
    classDef firewall fill:#ffebee,stroke:#b71c1c,stroke-width:2px
    classDef dns fill:#f3e5f5,stroke:#4a148c,stroke-width:2px
    classDef vm fill:#fff8e1,stroke:#f57f17,stroke-width:2px
    classDef vm_db fill:#e8f5e9,stroke:#1b5e20,stroke-width:2px
    classDef vm_mq fill:#e8f5e9,stroke:#1b5e20,stroke-width:2px
    classDef pe fill:#fce4ec,stroke:#880e4f,stroke-width:2px
    classDef kv fill:#f3e5f5,stroke:#4a148c,stroke-width:2px
    classDef mi fill:#e8f5e9,stroke:#1b5e20,stroke-width:2px
    classDef mon fill:#e1f5fe,stroke:#01579b,stroke-width:2px
    classDef backup fill:#f1f8e9,stroke:#33691e,stroke-width:2px
    classDef udr fill:#ffebee,stroke:#b71c1c,stroke-width:2px
    classDef internet fill:#fff3e0,stroke:#e65100,stroke-width:2px
    classDef admin fill:#f1f8e9,stroke:#33691e,stroke-width:2px
```

---

## 3. Network Security Groups (NSG) — Application Ports

All NSG rules are defined in `env/dev/terraform.tfvars` and `env/dev/main.tf`.

| Subnet | Rule | Port | Protocol | Source | Destination | Priority | Action | Purpose |
|--------|------|------|----------|--------|-------------|----------|--------|---------|
| snet-frontend | `allow_https_from_agw` | 80 | TCP | 10.0.3.0/24 | 10.10.1.0/24 | 100 | Allow | AGW → Frontend Nginx |
| snet-frontend | `allow_http_from_agw` | 80 | TCP | 10.0.3.0/24 | 10.10.1.0/24 | 110 | Allow | AGW → Frontend Nginx (HTTP) |
| snet-frontend | `allow_ssh_from_bastion` | 22 | TCP | AzureCloud | 10.10.1.0/24 | 120 | Allow | SSH via Azure Bastion |
| snet-backend | `allow_api_from_frontend` | 8000 | TCP | 10.10.1.0/24 | 10.10.2.0/24 | 100 | Allow | Frontend → FastAPI Ingestion |
| snet-backend | `allow_query_service_from_frontend` | 8001 | TCP | 10.10.1.0/24 | 10.10.2.0/24 | 110 | Allow | Frontend → FastAPI Query |
| snet-backend | `allow_ssh_from_bastion` | 22 | TCP | AzureCloud | 10.10.2.0/24 | 120 | Allow | SSH via Azure Bastion |
| snet-database | `allow_postgres_from_backend` | 5432 | TCP | 10.10.2.0/24 | 10.10.3.0/24 | 100 | Allow | Backend → PostgreSQL |
| snet-database | `allow_ssh_from_bastion` | 22 | TCP | AzureCloud | 10.10.3.0/24 | 110 | Allow | SSH via Azure Bastion |
| snet-messaging | `allow_rabbitmq_from_backend` | 5672 | TCP | 10.10.2.0/24 | 10.10.4.0/24 | 100 | Allow | Backend → RabbitMQ |
| snet-messaging | `allow_ssh_from_bastion` | 22 | TCP | AzureCloud | 10.10.4.0/24 | 110 | Allow | SSH via Azure Bastion |
| All | `deny_all_other_inbound` | All | All | * | * | 4000 | Deny | Deny all other inbound |

**Security guarantees:**
- No public IPs on Frontend, Backend, PostgreSQL, or RabbitMQ VMs.
- SSH port 22 is **never** exposed to the internet — only `AzureCloud` (Bastion management plane) is allowed.
- Database (5432) and Messaging (5672) ports are restricted to backend subnet only.

---

## 4. Cloud-Init Runtime Installation

Each VM uses a cloud-init template that installs and configures the application stack at first boot.

### 4.1 Frontend VM — Nginx + React Dashboard

**File:** `modules/linux-vm/cloud-init-frontend.tmpl`

Installs at runtime:
- nginx, Node.js 20 LTS, npm, curl, git
- Clones the NextOps Dashboard repository
- Configures `VITE_API_BASE_URL` and `VITE_COPILOT_API_BASE_URL`
- Builds static assets (`npm run build`)
- Copies build output to `/var/www/html/`
- Configures nginx site with proxy routes:
  - `/api/` → Backend Ingestion (10.10.2.4:8000)
  - `/query/` → Backend Query (10.10.2.4:8001)
- Starts and enables nginx

**Nginx site config:**
```nginx
server {
    listen 80 default_server;
    server_name _;
    root /var/www/html;
    index index.html;
    location / { try_files $uri $uri/ /index.html; }
    location /api/ { proxy_pass http://10.10.2.4:8000/; ... }
    location /query/ { proxy_pass http://10.10.2.4:8001/; ... }
}
```

### 4.2 Backend VM — FastAPI Ingestion + Query Services

**File:** `modules/linux-vm/cloud-init-backend.tmpl`

Installs at runtime:
- Python 3, python3-pip, git, curl
- Clones ingestion service and query service repositories
- Configures `DATABASE_URL` in each `config.py` pointing to PostgreSQL VM (10.10.3.4:5432)
- Installs Python dependencies (`pip install -r requirements.txt`)
- Starts ingestion service on port 8000 via uvicorn (background, nohup)
- Starts query service on port 8001 via uvicorn (background, nohup)

### 4.3 PostgreSQL VM — Self-Managed Database

**File:** `modules/postgresql-vm/cloud-init.tmpl`

Installs at runtime:
- PostgreSQL + postgresql-contrib
- Sets postgres user password
- Configures `listen_addresses = '*'` for remote connections
- Allows backend subnet (10.10.2.0/24) in `pg_hba.conf`
- Creates `nextops` database

### 4.4 RabbitMQ VM — Message Broker

**File:** `modules/rabbitmq-vm/cloud-init.tmpl`

Installs at runtime:
- rabbitmq-server
- Enables RabbitMQ management plugin
- Starts and enables rabbitmq-server

---

## 5. Centralized Credentials

Credentials are **never hardcoded** in `terraform.tfvars`. They are managed centrally under `scripts/`.

### 5.1 Credential Files

| File | Purpose | Gitignored? |
|------|---------|-------------|
| `scripts/credentials.auto.tfvars.example` | Template with placeholder values | No (committed) |
| `scripts/credentials.auto.tfvars` | Real credentials — generated at runtime | **Yes** |
| `env/dev/credentials.auto.tfvars` | Mirror — auto-loaded by Terraform | **Yes** |

### 5.2 Generate Credentials at Runtime

```powershell
# From the repository root
.\scripts\set-credentials.ps1 -AdminUsername "azureuser" -Force
```

This prompts for:
1. **SSH public key** (ssh-rsa, ssh-ed25519, or ecdsa-sha2- format)
2. **PostgreSQL admin password** (optional)
3. **RabbitMQ admin password** (optional)

Then writes `scripts/credentials.auto.tfvars` and mirrors it to `env/dev/credentials.auto.tfvars` so Terraform auto-loads it.

### 5.3 Example Credential File

```hcl
# CREDENTIALS — Centralized VM & Database credentials (dev)
# DO NOT COMMIT — this file is gitignored

admin_username        = "azureuser"
admin_ssh_public_key  = "ssh-rsa AAAAB3NzaC1yc2EAAAADAQABAAABgQ..."
postgresql_admin_password = "StrongPostgresPassword123!"
rabbitmq_admin_password   = "StrongRabbitMQPassword123!"
```

---

## 6. NextOps Application Deployment Guide

### Prerequisites

1. **Azure CLI:** `az login`
2. **Terraform:** `>= 1.17.0, < 2.0.0`
3. **AzureRM Provider:** `~> 5.16.0`
4. **SSH public key** for VM administration
5. **Git repository URLs** for:
   - NextOps Dashboard (React + Nginx)
   - NextOps Ingestion Service (FastAPI)
   - NextOps Query Service (FastAPI)

### Step 1: Generate Credentials

```powershell
# From repository root
.\scripts\set-credentials.ps1 -AdminUsername "azureuser" -Force
```

Enter your SSH public key when prompted. Optional: PostgreSQL and RabbitMQ passwords.

### Step 2: Configure Remote Backend (One-Time)

Edit `env/dev/provider.tf` — uncomment the `backend "azurerm"` block and update values:

```hcl
backend "azurerm" {
  resource_group_name  = "rg-tfstate-hub"
  storage_account_name = "<unique-state-storage-account>"
  container_name       = "tfstate"
  key                  = "workload/dev.tfstate"
  use_azuread_auth     = true
}
```

### Step 3: Bootstrap Remote State (One-Time)

```bash
cd bootstrap/backend
terraform init
terraform apply
```

### Step 4: Initialize Dev Environment

```bash
cd env/dev
terraform init -backend=true
terraform validate
terraform fmt -recursive -check
```

### Step 5: Plan (Read-Only — No Resources Created)

```bash
terraform plan -var-file=terraform.tfvars -out=tfplan
```

Review the plan output carefully. **No Azure resources are created during plan.**

### Step 6: Apply (Requires Explicit Approval)

```bash
terraform apply tfplan
```

### Step 7: Post-Deployment Application Setup

After Terraform apply completes, the cloud-init templates run automatically on each VM.

#### 7.1 Verify VMs via Azure Bastion

Connect to each VM through Azure Bastion (Azure Portal → VM → Connect → Bastion):

| VM | Private IP | Subnet | Purpose |
|----|-----------|--------|---------|
| Frontend | 10.10.1.4 | snet-frontend | Nginx + React Dashboard |
| Backend | 10.10.2.4 | snet-backend | FastAPI Ingestion (8000) + Query (8001) |
| PostgreSQL | 10.10.3.4 | snet-database | Database (5432) |
| RabbitMQ | 10.10.4.4 | snet-messaging | Message Broker (5672) |

#### 7.2 Initialize PostgreSQL Database

SSH to the PostgreSQL VM via Bastion, then:

```bash
# Create database and run schema scripts
sudo -u postgres psql -c "CREATE DATABASE nextops;"
sudo -u postgres psql -d nextops -f /path/to/01-extensions.sql
sudo -u postgres psql -d nextops -f /path/to/02-telemetry.sql
```

Verify tables:
```sql
SELECT table_name FROM information_schema.tables WHERE table_schema = 'public';
-- Expected: telemetry, alarms
```

#### 7.3 Verify Application Endpoints

**Frontend Dashboard:**
```bash
# Via Bastion or through AGW public IP
curl http://<FRONTEND_PRIVATE_IP>/health
# Expected: React app loads
```

**Backend Ingestion Service:**
```bash
curl http://<BACKEND_PRIVATE_IP>:8000/docs
# Expected: Swagger UI
curl http://<BACKEND_PRIVATE_IP>:8000/health
# Expected: Healthy
```

**Backend Query Service:**
```bash
curl http://<BACKEND_PRIVATE_IP>:8001/docs
# Expected: Swagger UI
curl http://<BACKEND_PRIVATE_IP>:8001/health
# Expected: Healthy
```

**PostgreSQL:**
```bash
sudo -u postgres psql -d nextops -c "SELECT * FROM pg_extension WHERE extname = 'pgcrypto';"
# Expected: pgcrypto extension installed
```

**RabbitMQ:**
```bash
sudo rabbitmqctl status
# Expected: RabbitMQ running with management plugin
```

#### 7.4 Sample Telemetry Ingestion Test

```bash
curl -X POST "http://<BACKEND_PRIVATE_IP>:8000/api/v1/telemetry/ingest" \
  -H "Content-Type: application/json" \
  -d '{
    "deviceId": "BOILER-01",
    "deviceType": "BOILER",
    "refineryRegion": "EAST-WING",
    "timestamp": "2026-11-14T10:00:00Z",
    "metrics": {
      "temperature": 542.5,
      "pressure": 175.4,
      "flow_rate": 210.0
    },
    "componentMetrics": {}
  }'
```

**Expected response:** `200 OK` with ingestion confirmation.

#### 7.5 Access Dashboard via Browser

Navigate to the Application Gateway public IP:
```
http://<AGW_PUBLIC_IP>
```

The NextOps Industrial Dashboard loads and connects to the live query service API.

---

## 7. Network Architecture: Hub-and-Spoke

### Hub VNet (10.0.0.0/16) — swedencentral

| Subnet | CIDR | Purpose |
|--------|------|---------|
| AzureFirewallSubnet | 10.0.1.0/24 | Azure Firewall (forced tunnel egress) |
| AzureBastionSubnet | 10.0.2.0/24 | Azure Bastion (secure admin) |
| snet-hub-agw | 10.0.3.0/24 | Application Gateway WAF_v2 |

### Spoke VNet (10.10.0.0/16) — swedencentral

| Subnet | CIDR | Purpose |
|--------|------|---------|
| snet-frontend | 10.10.1.0/24 | Frontend VM (Nginx + React) |
| snet-backend | 10.10.2.0/24 | Backend VM (FastAPI 8000/8001) |
| snet-database | 10.10.3.0/24 | PostgreSQL VM |
| snet-messaging | 10.10.4.0/24 | RabbitMQ VM |
| snet-private-endpoint | 10.10.5.0/24 | Private Endpoints (Key Vault, Storage) |

### VNet Peering (Bidirectional)

| Peering | Direction | Gateway Transit | Forwarded Traffic | Virtual Network Access |
|---------|-----------|-----------------|-------------------|----------------------|
| hub-to-spoke | Hub → Spoke | Disabled | Enabled | Enabled |
| spoke-to-hub | Spoke → Hub | Disabled | Enabled | Enabled |

---

## 8. Subnet CIDR Allocation Table

| Tier | Subnet Name | VNet | CIDR | Service Endpoints |
|------|-------------|------|------|-------------------|
| Platform | AzureFirewallSubnet | Hub | 10.0.1.0/24 | None |
| Platform | AzureBastionSubnet | Hub | 10.0.2.0/24 | None |
| Platform | snet-hub-agw | Hub | 10.0.3.0/24 | None |
| Workload | snet-frontend | Spoke | 10.10.1.0/24 | Microsoft.Storage |
| Workload | snet-backend | Spoke | 10.10.2.0/24 | Microsoft.Storage, Microsoft.KeyVault |
| Data | snet-database | Spoke | 10.10.3.0/24 | Microsoft.Storage |
| Data | snet-messaging | Spoke | 10.10.4.0/24 | Microsoft.Storage |
| Platform | snet-private-endpoint | Spoke | 10.10.5.0/24 | None |

---

## 9. UDR / Route Tables (Forced Tunneling)

| Route Table | Associated Subnets | Route | Next Hop Type | Next Hop IP |
|-------------|-------------------|-------|---------------|-------------|
| spoke-forced-tunnel | snet-frontend, snet-backend, snet-database, snet-messaging, snet-private-endpoint | 0.0.0.0/0 | VirtualAppliance | Azure Firewall Private IP (10.0.1.4) |

All egress from spoke workloads is forced through Hub Azure Firewall for inspection and filtering.

---

## 10. Azure Well-Architected Framework Alignment

| Pillar | Control | Implementation |
|--------|---------|---------------|
| **Security** | Identity & Access | Key Vault RBAC, Managed Identity, no hardcoded credentials |
| **Security** | Network Protection | NSGs, private endpoints, service endpoints, hub-and-spoke, forced tunneling |
| **Security** | Data Protection | Encryption at rest, HTTPS only (TLS 1.2), private storage access |
| **Security** | SSH Security | No public SSH — Azure Bastion only |
| **Reliability** | Availability Zones | AGW, Bastion, Public IPs across zones 1, 2, 3 |
| **Reliability** | Backup & Recovery | Recovery Services Vault, GRS, RPO 24h, RTO 4h |
| **Operational Excellence** | Automation | Terraform modules, OIDC CI/CD, state locking |
| **Operational Excellence** | Monitoring | Log Analytics, Application Insights |
| **Operational Excellence** | Tagging | Environment, Owner, CostCenter, Application, ManagedBy |
| **Performance Efficiency** | Network | Regional proximity (swedencentral), AGW load balancing |
| **Cost Optimization** | Right-Sizing | B-series VMs for dev, LRS storage |

---

## 11. Repository Structure & Module Catalog

```
azure-monolithic-infrastructure/
├── bootstrap/backend/              # One-time remote state storage
├── env/
│   ├── dev/                        # Dev environment (Hub-and-Spoke)
│   ├── staging/                    # Staging (copy of dev)
│   └── prod/                       # Production (copy of dev)
├── modules/
│   ├── resource-group/             # azurerm_resource_group
│   ├── vnet/                       # azurerm_virtual_network (Hub & Spoke)
│   ├── subnet/                     # azurerm_subnet
│   ├── public-ip/                  # azurerm_public_ip (AGW, Bastion, Firewall)
│   ├── nsg/                        # azurerm_network_security_group + rules
│   ├── nsg-association/            # azurerm_subnet_network_security_group_association
│   ├── linux-vm/                   # azurerm_linux_virtual_machine (Ubuntu LTS) + cloud-init
│   ├── postgresql-vm/              # PostgreSQL VM + managed disks + cloud-init
│   ├── rabbitmq-vm/                # RabbitMQ VM + managed disks + cloud-init
│   ├── application-gateway/        # WAF_v2 (Zones 1-3)
│   ├── bastion/                    # Azure Bastion (Zones 1-3)
│   ├── key-vault/                  # Key Vault (RBAC, purge protection, private)
│   ├── storage-account/            # Storage Account + Container (private)
│   ├── load-balancer/              # Internal LB (optional)
│   ├── firewall/                   # Azure Firewall (Hub)
│   ├── vnet-peering/               # Bidirectional Hub-to-Spoke
│   ├── route-table/                # UDR (forced tunneling)
│   ├── route-table-association/    # Subnet → Route Table
│   ├── front-door/                 # Front Door (optional, future)
│   ├── private-endpoint-and-dns/   # Private DNS Zones, VNet Links, Private Endpoints
│   ├── monitoring/                 # Log Analytics + Application Insights
│   ├── backup/                     # Recovery Services Vault (GRS)
│   └── vmss/                       # VM Scale Sets (optional, stateless tiers)
├── scripts/
│   ├── set-credentials.ps1         # Runtime credential generator
│   └── credentials.auto.tfvars.example  # Credential template
├── .github/workflows/              # OIDC CI/CD pipeline (13 stages)
├── .tflint.hcl                     # TFLint configuration
├── .checkov.yml                    # Checkov security scanning
├── infracost.yml                   # Cost estimation
├── README.md
└── .gitignore
```

---

## 12. Variable Conventions & FinOps Tagging

### Mandatory Governance Tags

All resources receive these tags via `common_tags` in `locals.tf`:

| Tag | Example Value | Purpose |
|-----|---------------|---------|
| `Environment` | dev | Environment tier |
| `Owner` | platform-team | Accountability |
| `CostCenter` | it | Chargeback |
| `Application` | nextops-industrial | Application identification |
| `ManagedBy` | terraform | IaC provenance |

---

## 13. Security & Compliance Controls

| Control | Implementation | Validation |
|---------|---------------|------------|
| No public IPs on VMs | `public_ip_enabled = false` | Checkov: CKV_AZURE_13 |
| SSH never exposed publicly | NSG denies port 22 from `*`; allows `AzureCloud` only | TFLint + Checkov |
| Managed Identity | VM → Key Vault / Storage | Checkov: CKV_AZURE_20 |
| Key Vault RBAC | `rbac_authorization_enabled = true` | Checkov: CKV_AZURE_3 |
| Key Vault Purge Protection | `purge_protection_enabled = true` | Checkov: CKV_AZURE_4 |
| Key Vault Private Access | `public_network_access_enabled = false` | Checkov: CKV_AZURE_7 |
| Storage Private Access | `public_network_access_enabled = false` | Checkov: CKV_AZURE_10 |
| Storage TLS 1.2 | `min_tls_version = TLS1_2` | Checkov |
| Forced Tunneling | UDR `0.0.0.0/0` → Firewall private IP | Manual review |
| WAF Managed Rules | OWASP 3.2, Prevention mode | Checkov |
| No Hardcoded Secrets | Key Vault + Managed Identity + centralized credentials script | Gitleaks scan |
| Database Port Restriction | PostgreSQL 5432 restricted to backend subnet only | NSG validation |
| Messaging Port Restriction | RabbitMQ 5672 restricted to backend subnet only | NSG validation |

---

## 14. 13-Stage CI/CD Pipeline

| Stage | Tool | Purpose | Gate |
|-------|------|---------|------|
| 1 | `terraform fmt` | Code formatting | Block on fail |
| 2 | `terraform init` | Provider & module installation | Block on fail |
| 3 | `terraform validate` | Configuration validation | Block on fail |
| 4 | TFLint | Terraform linting | Block on fail |
| 5 | Checkov | Security scanning | Block on fail |
| 6 | tfsec | Security scanning | Block on fail |
| 7 | Gitleaks | Secret detection | Block on fail |
| 8 | OPA/Conftest | Policy as code | Block on fail |
| 9 | `terraform plan` | Execution plan | Saved plan artifact |
| 10 | Infracost | Cost estimation | Informational |
| 11 | Manual Approval | Production gate | Required for main |
| 12 | `terraform apply` | Infrastructure deployment | Exact saved plan only |
| 13 | Post-deployment Verification | Output validation | Informational |

**Authentication:** Azure OIDC (Workload Identity Federation)  
**Required secrets:** `AZURE_CLIENT_ID`, `AZURE_TENANT_ID`, `AZURE_SUBSCRIPTION_ID`

---

## 15. Terraform Deployment Runbook

### Step 1: Bootstrap Remote State (One-Time)

```bash
cd bootstrap/backend
terraform init
terraform apply
```

### Step 2: Configure Remote Backend

Edit `env/dev/provider.tf` — uncomment the `backend "azurerm"` block:

```hcl
backend "azurerm" {
  resource_group_name  = "rg-tfstate-hub"
  storage_account_name = "<unique-state-storage>"
  container_name       = "tfstate"
  key                  = "workload/dev.tfstate"
  use_azuread_auth     = true
}
```

### Step 3: Initialize & Validate (Dev)

```bash
cd env/dev
terraform init -backend=true
terraform validate
terraform fmt -recursive -check
```

### Step 4: Plan (Read-Only — No Resources Created)

```bash
terraform plan -var-file=terraform.tfvars -out=tfplan
```

### Step 5: Apply (Requires Explicit Approval)

```bash
terraform apply tfplan
```

### Step 6: Verify Deployment

```bash
terraform output -json
```

---

## 16. Validation Status & Phase Tracker

| Phase | Status | Details |
|-------|--------|---------|
| Architecture Design | ✅ Complete | Hub-and-Spoke, WAF alignment |
| NSG Rules (Application Ports) | ✅ Complete | 80, 8000, 8001, 5432, 5672, 22 (Bastion) |
| Cloud-Init Templates | ✅ Complete | Frontend, Backend, PostgreSQL, RabbitMQ |
| Centralized Credentials | ✅ Complete | `scripts/set-credentials.ps1` + `credentials.auto.tfvars` |
| Terraform Version | ✅ Complete | `>= 1.17.0, < 2.0.0`, `azurerm ~> 5.16.0` |
| Location | ✅ Complete | `swedencentral` (Sweden Central) |
| `terraform validate` | ✅ Pass | Zero errors, zero warnings |
| `terraform fmt` | ✅ Pass | Clean |
| `terraform apply` | ⏳ Not run | No billable resources created |

---

## 17. Known Limitations & Roadmap

| Limitation | Status | Resolution |
|------------|--------|------------|
| Cloud-init repository URLs | Placeholder | Replace `<YOUR_REPO_URL>` in templates before apply |
| PostgreSQL credentials | Placeholder | Set via `scripts/set-credentials.ps1` |
| Cloud-init templates not yet tested on apply | Not tested | Will execute on first `terraform apply` |
| Front Door integration | Commented out | Uncomment when AGW blocks are populated |
| Azure Firewall rule collections | Empty | Add rules when security policies are defined |
| Staging / Prod environments | Not created | Copy `env/dev`, adjust `terraform.tfvars` |
| Cost estimates | Not populated | Run `infracost breakdown` for real estimates |

---

## 18. License

This project is provided as infrastructure-as-code for enterprise architecture purposes. No billable Azure resources are created by cloning this repository.
