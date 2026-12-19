<div align="center">

# 🏗️ 3-Tier College Registration App
### Azure AKS · Jenkins CI/CD · Terraform · Docker · Azure Database for MySQL

![Azure](https://img.shields.io/badge/Microsoft%20Azure-AKS-0078D4?style=for-the-badge&logo=microsoftazure&logoColor=white)
![Jenkins](https://img.shields.io/badge/Jenkins-CI%2FCD-D24939?style=for-the-badge&logo=jenkins&logoColor=white)
![Docker](https://img.shields.io/badge/Docker-Hub-2496ED?style=for-the-badge&logo=docker&logoColor=white)
![Terraform](https://img.shields.io/badge/Terraform-IaC-7B42BC?style=for-the-badge&logo=terraform&logoColor=white)
![Spring Boot](https://img.shields.io/badge/Spring%20Boot-3.3.5-6DB33F?style=for-the-badge&logo=springboot&logoColor=white)
![React](https://img.shields.io/badge/React-18-61DAFB?style=for-the-badge&logo=react&logoColor=black)
![MySQL](https://img.shields.io/badge/Azure%20MySQL-8.4-4479A1?style=for-the-badge&logo=mysql&logoColor=white)

> A cloud-native **3-tier web application** for college student registration — containerized with Docker, orchestrated on **Azure Kubernetes Service (AKS)** behind an **NGINX Ingress Controller**, backed by **Azure Database for MySQL Flexible Server**, provisioned with **Terraform**, and deployed via automated **Jenkins CI/CD pipelines**.

</div>

---

## 📋 Table of Contents

- [Architecture Overview](#-architecture-overview)
- [Tech Stack](#-tech-stack)
- [Project Structure](#-project-structure)
- [CI/CD Pipelines](#-cicd-pipelines)
- [Azure Infrastructure](#-azure-infrastructure)
- [Kubernetes Workloads & Ingress](#-kubernetes-workloads--ingress)
- [Application UI](#-application-ui)
- [Database Setup](#-database-setup)
- [Local Development (Docker Compose)](#-local-development-docker-compose)
- [Deployment Guide](#-deployment-guide)
- [Future Improvements](#-future-improvements)

---

## 🏛️ Architecture Overview

![Azure Architecture Diagram](images/azure-architecture-diagram.png)

> **CI/CD Flow:** `Developer` → `GitHub` → `Jenkins` → `Docker Hub` → `Azure AKS`  
> **Traffic Flow:** `User` → `20.244.68.36.nip.io` → `NGINX Ingress LoadBalancer (20.244.68.36)` → `frontend-svc (ClusterIP)` / `backend-svc (ClusterIP)` → `Azure Database for MySQL (student-db)`

| Concern | Solution |
|---|---|
| **Networking** | Azure VNet (`vnet-centralindia-1`, `172.16.0.0/16`) with public (`snet-centralindia-1`) & private (`private-subnet`) subnets |
| **Compute Isolation** | AKS worker nodes deployed in `private-subnet` using Azure CNI Overlay (`192.168.0.0/16` pod CIDR) |
| **Auto-Scaling** | AKS `system` node pool (`Standard_D2s_v3`) auto-scales 1–3 nodes |
| **Traffic Routing** | `ingress-nginx` LoadBalancer (`20.244.68.36`) routes external traffic to internal `ClusterIP` services |
| **Pipeline Separation** | 3 independent Jenkins pipelines (`aks-cluster` / `backend` / `frontend`) |
| **Managed Database** | Azure Database for MySQL Flexible Server (`student-db`, MySQL 8.4, `B1ms`) |
| **Container Registry** | Docker Hub (`abhishekakurhade/3tier-backend`, `abhishekakurhade/3tier-frontend`) |

---

## 🛠️ Tech Stack

| Layer | Technology | Version / Details |
|---|---|---|
| **Frontend** | React + Vite + Apache `httpd` | React 18.3.1, Axios 1.7.7, served on port 80 |
| **Backend** | Spring Boot + Spring Data JPA | Java 17, Spring Boot 3.3.5, port 8080 |
| **Database** | Azure Database for MySQL Flexible Server | MySQL 8.4, Burstable `B1ms` (1 vCore, 2 GiB RAM, 20 GB) |
| **Containerization** | Docker (multi-stage builds) | Docker Hub: `abhishekakurhade` |
| **Orchestration** | Azure Kubernetes Service (AKS) | Cluster: `my-aks-cluster` (Free tier) |
| **Ingress** | NGINX Ingress Controller | `ingress-nginx` (`LoadBalancer`: `20.244.68.36`) |
| **IaC** | Terraform (`azurerm ~> 4.0`) | AKS cluster, User-Assigned Identity, RBAC & node pool |
| **CI/CD** | Jenkins | 3 declarative pipelines |
| **Build Tools** | Maven (`backend`) / npm + Vite (`frontend`) | — |

---

## 📁 Project Structure

```
Azure-3-tier/
├── 📄 main.tf                          # Terraform — AKS cluster, Managed Identity, RBAC & node pool
├── 📄 compose.yml                      # Docker Compose for local development
├── 📄 DB_README.md                     # Local MariaDB/MySQL setup & schema guide
├── 📄 README.md                        # Azure deployment documentation (this file)
├── 📁 images/                          # Architecture diagram, Azure Portal, Jenkins & UI screenshots
│   ├── azure-architecture-diagram.png
│   ├── vnet.jpg
│   ├── jenkins-aks-cluster.jpg
│   ├── jenkin-backend.jpg
│   ├── jenkin-frontend.jpg
│   ├── aks-cluster.jpg
│   ├── aks-service.jpg
│   ├── azure-mysql.jpg
│   └── frontend.jpg
│
├── 📁 backend/                         # Spring Boot REST API
│   ├── dockerfile                      # Multi-stage: Maven 3.8.3 (JDK 17) → Temurin 17 JRE Alpine
│   ├── pom.xml                         # Spring Boot 3.3.5, JPA, MariaDB/MySQL driver, Lombok
│   ├── backend-pod.yaml                # K8s Pod manifest
│   ├── backend-svc.yaml                # K8s Service manifest
│   └── src/main/
│       ├── java/com/student/registration/student_registration_backend/
│       │   ├── config/WebConfig.java   # CORS configuration for /api/**
│       │   ├── controller/UserController.java  # POST /api/register, GET/DELETE /api/users
│       │   ├── model/User.java         # Student JPA entity
│       │   └── repository/UserRepository.java  # Spring Data JPA repository
│       └── resources/
│           └── application.properties  # DB datasource config
│
└── 📁 frontend/                        # React + Vite SPA
    ├── dockerfile                      # Node 24 Alpine build → Apache httpd (Alpine)
    ├── frontend-deploy.yml             # K8s Deployment (3 replicas)
    ├── frontend-svc.yml                # K8s Service manifest
    ├── package.json                    # React 18, Axios, React Router
    └── src/
        ├── components/
        │   ├── RegistrationForm.jsx    # Student registration form & user table
        │   └── Modal.jsx
        ├── api/userService.js          # Axios API calls using VITE_API_URL
        ├── hooks/useRegistrationForm.js
        └── App.jsx
```

---

## 🔄 CI/CD Pipelines

Three Jenkins pipelines automate infrastructure provisioning and application delivery — **AKS infrastructure → backend → frontend**.

---

### Pipeline 1 — `azure-3-tier-application-aks-cluster` (Terraform · AKS Provisioning)

![Jenkins AKS Cluster Pipeline](images/jenkins-aks-cluster.jpg)

| Stage | What It Does | Observed Time (Build #7) |
|---|---|---|
| `clone code` | Clones the GitHub repository into the Jenkins workspace | `986ms` |
| `create AKS` | Runs `terraform init` & `terraform apply` to provision `my-aks-cluster` | `4min 46s` |

- **Build `#7`** (Dec 18, 22:51) — **SUCCESS** (Full run: `~4min 48s`)

---

### Pipeline 2 — `azure-3-tier-application-backend` (Spring Boot · Docker · AKS Deploy)

![Jenkins Backend Pipeline](images/jenkin-backend.jpg)

| Stage | What It Does | Avg Time | Build #6 |
|---|---|---|---|
| `clone` | Clones the repository | `~1–4s` | `4s` |
| `build image` | Multi-stage `docker build` (Maven builds JAR → Temurin 17 JRE Alpine) | `22s` | `51s` |
| `push on docker` | Pushes image to Docker Hub (`abhishekakurhade/3tier-backend`) | `6s` | `11s` |
| `deploy on aks` | Deploys backend Pod & `backend-svc` to `my-aks-cluster` | `6s` | `16s` |

- **Build `#6`** (Dec 19, 00:36, 2 commits) — **SUCCESS** (Average full run: `~53s`)
- **Build `#5`** (Dec 19, 00:05) — **SUCCESS**

---

### Pipeline 3 — `azure-3-tier-application-frontend` (React · Docker · AKS Deploy)

![Jenkins Frontend Pipeline](images/jenkin-frontend.jpg)

| Stage | What It Does | Avg Time | Build #6 |
|---|---|---|---|
| `clone` | Clones the repository | `1s` | `757ms` |
| `build image` | `npm install && npm run build` → copies `dist/` into Apache `httpd` | `9s` | `359ms` |
| `push on docker` | Pushes image to Docker Hub (`abhishekakurhade/3tier-frontend`) | `7s` | `5s` |
| `deploy on aks` | Deploys frontend Deployment (3 replicas) & `frontend-svc` to AKS | `2min 27s` | `4s` |

- **Build `#6`** (Dec 19, 01:17) — All 4 stages passed in Stage View (`757ms` + `359ms` + `5s` + `4s`).

---

## ☁️ Azure Infrastructure

### Virtual Network — `vnet-centralindia-1`

![Azure Virtual Network](images/vnet.jpg)

| Property | Value |
|---|---|
| **VNet Name** | `vnet-centralindia-1` |
| **Virtual Network ID** | `21a91bf8-def1-45b8-8791-0702380e7787` |
| **Resource Group** | `newgrp` |
| **Location** | `Central India` |
| **Address Space** | `172.16.0.0/16` |
| **Subnets** | 2 subnets: `snet-centralindia-1` (public) & `private-subnet` (private) |
| **DNS Servers** | Azure-provided DNS service |

---

### AKS Cluster — `my-aks-cluster`

![Azure AKS Cluster Insights](images/aks-cluster.jpg)

Provisioned via `main.tf` into existing resource group `newgrp` and virtual network `vnet-centralindia-1`:

| Property | Value |
|---|---|
| **Cluster Name** | `my-aks-cluster` |
| **Resource Group** | `newgrp` |
| **Location** | `Central India` |
| **SKU Tier** | `Free` |
| **Private Cluster** | `false` (public API endpoint for `kubectl`) |
| **Managed Identity** | User-Assigned (`my-aks-cluster-identity`) with `Network Contributor` on both subnets |
| **Default Node Pool** | `system` (`VirtualMachineScaleSets`) in `private-subnet` |
| **VM Size** | `Standard_D2s_v3` |
| **OS Disk** | `30 GB` Managed |
| **Node Scaling** | Min: `1` / Desired: `2` / Max: `3` (`auto_scaling_enabled = true`) |
| **Network Plugin** | `azure` CNI (`overlay` mode) |
| **Service CIDR / DNS IP** | `10.0.0.0/16` / `10.0.0.10` |
| **Pod CIDR** | `192.168.0.0/16` |
| **Load Balancer / Outbound** | `standard` SKU / `loadBalancer` |
| **Monitor (Insights) Snapshot** | `1` Ready Node, `15` Running Pods (0 Failed / 0 Pending) |

---

### Azure Database for MySQL Flexible Server — `student-db`

![Azure Database for MySQL](images/azure-mysql.jpg)

| Property | Value |
|---|---|
| **Server Name** | `student-db` |
| **Resource Group** | `newgrp` |
| **Location / AZ** | `East Asia` · Availability Zone `2` |
| **Status** | ✅ `Ready` |
| **Endpoint** | `student-db.mysql.database.azure.com` |
| **Administrator Login** | `dbadmin` |
| **Compute & Storage** | `Burstable`, `B1ms` (1 vCore, 2 GiB RAM, 20 GB storage, 360 IOPS) |
| **MySQL Version** | `8.4` |

---

## ☸️ Kubernetes Workloads & Ingress

![AKS Services and Ingress](images/aks-service.jpg)

Instead of exposing each tier with separate cloud LoadBalancers, the Azure deployment routes all external HTTP traffic through **NGINX Ingress Controller** (`ingress-nginx`) to internal `ClusterIP` services:

| Service | Namespace | Type | Cluster IP | External IP | Ports |
|---|---|---|---|---|---|
| `ingress-nginx-nginx-ingress-controller` | `ingress-nginx` | `LoadBalancer` | `10.0.43.57` | `20.244.68.36` | `80:31332/TCP, 443/...` |
| `frontend-svc` | `default` | `ClusterIP` | `10.0.59.124` | — | `80/TCP` |
| `backend-svc` | `default` | `ClusterIP` | `10.0.143.145` | — | `8080/TCP` |
| `metrics-server` | `kube-system` | `ClusterIP` | `10.0.94.245` | — | `443/TCP` |
| `kube-dns` | `kube-system` | `ClusterIP` | `10.0.0.10` | — | `53/UDP, 53/TCP` |
| `kubernetes` | `default` | `ClusterIP` | `10.0.0.1` | — | `443/TCP` |

---

## 🖥️ Application UI

![Application UI on Azure](images/frontend.jpg)

The deployed application is a **College Student Registration System** accessible via `nip.io` DNS mapped to the NGINX Ingress LoadBalancer IP:

```
http://20.244.68.36.nip.io
```

**Form Fields:** `Name` · `Email` · `Course` · `Highest Education` · `Percentage` · `Branch Or Stream` · `Mobile Number`

**REST API Endpoints (`UserController`):**
- `POST /api/register` — Register a new student record in Azure MySQL
- `GET /api/users` — Fetch all registered students into the table
- `DELETE /api/users/{id}` — Delete a student record by ID

---

## 🗄️ Database Setup

> See [DB_README.md](DB_README.md) for local database installation notes.

**Database name:** `student_db` (hosted on `student-db.mysql.database.azure.com`)

### Create the Database & Schema

Connect to your Azure Database for MySQL Flexible Server (`dbadmin@student-db.mysql.database.azure.com`) and run:

```sql
CREATE DATABASE IF NOT EXISTS student_db;
USE student_db;

CREATE TABLE `students` (
  `id`             bigint(20)   NOT NULL AUTO_INCREMENT,
  `name`           varchar(255) DEFAULT NULL,
  `email`          varchar(255) DEFAULT NULL,
  `course`         varchar(255) DEFAULT NULL,
  `student_class`  varchar(255) DEFAULT NULL,
  `percentage`     double       DEFAULT NULL,
  `branch`         varchar(255) DEFAULT NULL,
  `mobile_number`  varchar(255) DEFAULT NULL,
  PRIMARY KEY (`id`)
) ENGINE=InnoDB AUTO_INCREMENT=1 DEFAULT CHARSET=latin1;
```

### Backend Datasource Configuration (`backend/src/main/resources/application.properties`)

Update the datasource URL and credentials to point to your Azure MySQL server before building the backend image:

```properties
server.port=8080

spring.datasource.url=jdbc:mariadb://student-db.mysql.database.azure.com:3306/student_db?sslMode=trust
spring.datasource.username=dbadmin
spring.datasource.password=<DB_PASSWORD>

spring.jpa.hibernate.ddl-auto=update
spring.jpa.show-sql=true
```

> ⚠️ **Security Note:** Never commit real database passwords to Git. Inject credentials via Kubernetes `Secret` / environment variables (`SPRING_DATASOURCE_URL`, `SPRING_DATASOURCE_USERNAME`, `SPRING_DATASOURCE_PASSWORD`) in production.

---

## 🐳 Local Development (Docker Compose)

```bash
# 1. Clone the repository
git clone https://github.com/<your-username>/Azure-3-tier.git
cd Azure-3-tier

# 2. Configure backend/src/main/resources/application.properties and frontend/.env
#    VITE_API_URL=http://localhost:8080/api

# 3. Build and start frontend + backend
docker compose up --build

# 4. Access locally
#    Frontend  →  http://localhost
#    Backend   →  http://localhost:8080
```

> **Note:** `compose.yml` runs the `frontend` and `backend` containers only. Point `application.properties` to a local MySQL/MariaDB instance or your Azure MySQL server.

---

## 🚀 Deployment Guide

### Prerequisites

| Requirement | Details |
|---|---|
| **Azure Subscription** | Permissions to create AKS, Managed Identities, and Role Assignments in `newgrp` |
| **Azure CLI (`az`)** | Installed and authenticated (`az login`) |
| **Terraform ≥ 1.5.0** | Installed on the Jenkins agent (`azurerm ~> 4.0`) |
| **kubectl & Helm** | Installed on the Jenkins agent for AKS & `ingress-nginx` deployment |
| **Jenkins** | Pipeline & Docker plugins installed with Docker Hub + Azure/kubeconfig credentials |
| **Docker Hub** | Repositories `abhishekakurhade/3tier-backend` and `abhishekakurhade/3tier-frontend` |

---

### Step 1 — Create Azure VNet & Subnets

Ensure the virtual network and subnets referenced by `main.tf` exist in resource group `newgrp` (`Central India`):
- Virtual Network: `vnet-centralindia-1` (`172.16.0.0/16`)
- Public Subnet: `snet-centralindia-1`
- Private Subnet: `private-subnet`

---

### Step 2 — Provision AKS with Terraform (`azure-3-tier-application-aks-cluster`)

`main.tf` looks up `newgrp`, `vnet-centralindia-1`, `snet-centralindia-1`, and `private-subnet`, creates `my-aks-cluster-identity` with `Network Contributor` RBAC, waits 60s for propagation, and deploys `my-aks-cluster` with an auto-scaling `Standard_D2s_v3` node pool (1–3 nodes).

```bash
az login
terraform init
terraform plan
terraform apply -auto-approve

# Fetch kubeconfig for kubectl
az aks get-credentials --resource-group newgrp --name my-aks-cluster
kubectl get nodes
```

---

### Step 3 — Provision Azure Database for MySQL (`student-db`)

1. In **Azure Portal → Azure Database for MySQL flexible servers → Create**, set:
   - **Resource group:** `newgrp`
   - **Server name:** `student-db`
   - **Compute + storage:** `Burstable, B1ms` (1 vCore, 2 GiB RAM, 20 GB)
   - **MySQL version:** `8.4`
   - **Admin username:** `dbadmin`
2. Configure **Networking** firewall rules to allow AKS outbound access (or Azure services) on port `3306`.
3. Create the `student_db` database and `students` table.

---

### Step 4 — Install NGINX Ingress Controller on AKS

```bash
helm repo add ingress-nginx https://kubernetes.github.io/ingress-nginx
helm repo update

helm install ingress-nginx ingress-nginx/ingress-nginx \
  --namespace ingress-nginx --create-namespace

# Wait for the External IP (e.g., 20.244.68.36)
kubectl get svc -n ingress-nginx
```

---

### Step 5 — Deploy Backend (`azure-3-tier-application-backend`)

1. Update `backend/src/main/resources/application.properties` with `student-db.mysql.database.azure.com:3306/student_db` and credentials (or supply them as Kubernetes environment variables).
2. Note: `backend/dockerfile` exposes port `8080` (`server.port=8080`), so ensure `backend/backend-pod.yaml` uses `containerPort: 8080` and `backend/backend-svc.yaml` uses `type: ClusterIP` when routing through NGINX Ingress.
3. Run the `azure-3-tier-application-backend` Jenkins pipeline (`clone` → `build image` → `push on docker` → `deploy on aks`).

---

### Step 6 — Deploy Frontend (`azure-3-tier-application-frontend`)

1. Update `frontend/.env` with your Ingress URL so the browser calls the backend through Ingress:
   ```env
   VITE_API_URL=http://20.244.68.36.nip.io/api
   ```
2. Set `frontend/frontend-svc.yml` to `type: ClusterIP` (port `80`) and configure an Ingress resource routing `/` → `frontend-svc:80` and `/api` → `backend-svc:8080` for host `20.244.68.36.nip.io`.
3. Run the `azure-3-tier-application-frontend` Jenkins pipeline (`clone` → `build image` → `push on docker` → `deploy on aks`).
4. Open `http://20.244.68.36.nip.io` in your browser.

---

## 🔮 Future Improvements

| Item | Description |
|---|---|
| **Kubernetes Secrets / Azure Key Vault** | Move MySQL credentials out of `application.properties` using Key Vault CSI Driver or K8s Secrets |
| **Backend Deployment** | Convert `backend-pod.yaml` (`Pod`) to a `Deployment` for zero-downtime rolling updates and HPA |
| **TLS / HTTPS** | Add `cert-manager` + Let's Encrypt on NGINX Ingress with a custom domain |
| **Private MySQL Networking** | Integrate `student-db` with a dedicated delegated VNet subnet + Private DNS Zone |
| **Azure Container Registry (ACR)** | Replace Docker Hub with private ACR attached directly to AKS (`aks_acr_pull`) |
| **Helm Charts** | Package `frontend`, `backend`, and `Ingress` manifests into a single versioned Helm chart |
| **Horizontal Pod Autoscaler** | Auto-scale frontend & backend pods based on CPU/memory metrics |

---

<div align="center">

**Made with ❤️ by Abhishek Kurhade**

![Docker Hub](https://img.shields.io/badge/Docker%20Hub-abhishekakurhade-2496ED?style=flat-square&logo=docker)
![Azure](https://img.shields.io/badge/Azure-Central%20India%20%7C%20East%20Asia-0078D4?style=flat-square&logo=microsoftazure)

</div>
