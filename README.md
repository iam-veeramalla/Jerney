# 🛤️ Jerney — End-to-End DevSecOps on AWS EKS

Jerney is a three-tier blog application built with **React, Node.js/Express, and PostgreSQL**. This repository's `devops` branch extends the application with an end-to-end DevSecOps workflow using Docker, Terraform, Kubernetes, GitHub Actions, and Argo CD.

The project demonstrates infrastructure provisioning, containerization, automated CI/CD, security scanning, container image publishing, and GitOps-based deployment on **Amazon EKS with Auto Mode**.

> **Project status:** The AWS infrastructure used for the demonstration has since been decommissioned. The source code, Terraform configurations, Kubernetes manifests, and CI/CD workflow are retained in this repository as the project implementation.

---

## 🚀 Project Overview

### Key Highlights

- Provisioned AWS infrastructure using Terraform.
- Created an Amazon EKS cluster using EKS Auto Mode.
- Containerized the frontend and backend using Docker.
- Used GitHub Container Registry (GHCR) to store container images.
- Built a multi-stage CI/CD pipeline using GitHub Actions.
- Integrated automated code, dependency, container image, IaC, and Dockerfile checks.
- Automated Kubernetes image-tag updates after successful pipeline execution.
- Configured Argo CD for GitOps-based application deployment.
- Deployed the application using Kubernetes Deployments, Services, and persistent storage.

## 🏗️ Application Architecture

The application follows a three-tier architecture:

```mermaid
flowchart LR
    U["User / Browser"] --> N["Nginx Frontend"]
    N -->|"API Requests"| B["Node.js / Express Backend"]
    B --> D[("PostgreSQL Database")]
```

| Component | Technology | Responsibility |
|---|---|---|
| Presentation | React + Vite | User interface |
| Web Server | Nginx | Serves frontend and proxies API requests |
| Application | Node.js + Express | REST API and business logic |
| Database | PostgreSQL | Stores posts and comments |

## ☁️ AWS Infrastructure

Infrastructure was provisioned using **Terraform**.

### AWS Services

- **Amazon VPC:** Custom VPC with public and private subnets across three Availability Zones.
- **Amazon EKS:** Managed Kubernetes control plane with EKS Auto Mode.
- **EKS Auto Mode:** Uses `general-purpose` and `system` node pools.
- **Amazon EBS:** Encrypted gp3 persistent storage for PostgreSQL.
- **Amazon CloudWatch:** EKS control-plane logging.

### Infrastructure Configuration

- VPC CIDR: `10.0.0.0/16`
- Region: `us-east-1`
- EKS cluster: `jerney-eks`
- Kubernetes version configured in Terraform: `1.32`
- Three public and three private subnets.
- Single NAT Gateway configuration.
- Public and private EKS API endpoint access.

### Terraform Workflow

```bash
cd terraform

# Initialize Terraform
terraform init

# Validate configuration
terraform validate

# Review infrastructure changes
terraform plan

# Provision AWS infrastructure
terraform apply
```

After provisioning, configure `kubectl`:

```bash
aws eks update-kubeconfig \
  --region us-east-1 \
  --name jerney-eks

kubectl get nodes
```

**Note:** Terraform currently uses local state by default. An S3 backend example is present but commented out. Configure remote state appropriately before collaborative use.

## 🐳 Containerization

The frontend and backend are packaged as separate Docker images.

### Frontend
- React application built using Vite.
- Multi-stage Docker build.
- Nginx serves the production build.
- Runs as a non-root user.
- Exposes port `8080` inside the container.

### Backend
- Node.js and Express REST API.
- Multi-stage Docker build.
- Uses Alpine-based images.
- Runs as a non-root user.
- Uses `dumb-init` for process management.
- Exposes port `5000`.

### Local Docker Compose

Run the application locally:

```bash
docker compose up --build -d
```

Check running containers:

```bash
docker compose ps
```

View logs:

```bash
docker compose logs -f
```

Access the application:

```text
http://localhost
```

Stop the containers:

```bash
docker compose down
```

The Compose configuration is intended for local demonstration. Its database configuration uses static demo values; replace these with properly managed secrets before using it in any shared or exposed environment.

## ☸️ Kubernetes Deployment

The application is deployed to Amazon EKS using Kubernetes manifests.

### Kubernetes Resources

| Resource | Configuration |
|---|---|
| Namespace | `jerney` |
| Frontend Deployment | 2 replicas |
| Backend Deployment | 2 replicas |
| PostgreSQL Deployment | 1 replica |
| Frontend Service | NodePort |
| Backend Service | ClusterIP |
| Database Service | ClusterIP |
| Persistent Storage | 10 GiB EBS gp3 PVC |
| Storage Encryption | Enabled |
| Network Policies | Frontend-to-backend and backend-to-database ingress rules |

Additional Kubernetes configurations include:

- Liveness and readiness probes.
- CPU and memory requests and limits.
- Non-root security contexts for frontend and backend.
- Disabled service-account token automounting.
- Restricted container capabilities.
- Persistent storage for PostgreSQL.

### Accessing the Application

The frontend was accessed during the demonstration using Kubernetes port forwarding:

```bash
kubectl port-forward \
  svc/jerney-frontend \
  8080:80 \
  -n jerney
```

Open:

```text
http://localhost:8080
```

## ⚙️ CI/CD Pipeline — GitHub Actions

The project uses GitHub Actions to automate the CI/CD workflow.

### Pipeline Stages

```mermaid
flowchart TD
    A["Developer Push / Pull Request"] --> B["Code Linting"]
    B --> C["Dependency Audit"]
    C --> D["Build Docker Images"]
    D --> E["Push Images to GHCR"]
    E --> F["Trivy Image Scan"]
    B --> G["Checkov IaC Scan"]
    D --> H["Hadolint Dockerfile Check"]
    F --> I["Update Kubernetes Image Tags"]
    G --> I
    H --> I
    I --> J["Commit Updated Manifest"]
    J --> K["Argo CD Detects Git Change"]
    K --> L["Deploy to Amazon EKS"]
```

### Pipeline Tools

| Stage | Tool | Purpose |
|---|---|---|
| Code Linting | ESLint | Checks frontend and backend code |
| Dependency Audit | npm audit | Checks Node.js dependencies |
| Image Build | Docker Buildx | Builds container images |
| Image Registry | GHCR | Stores frontend and backend images |
| Image Scanning | Trivy | Scans container images for vulnerabilities |
| IaC Scanning | Checkov | Checks Terraform and Kubernetes configurations |
| Dockerfile Linting | Hadolint | Checks Dockerfile best practices |
| CI/CD Automation | GitHub Actions | Executes the pipeline |

### Image Publishing

The pipeline publishes two images:

```text
ghcr.io/kalim-patel/jerney/jerney-backend
ghcr.io/kalim-patel/jerney/jerney-frontend
```

Images are tagged using the commit SHA and branch metadata. The default branch also receives the `latest` tag.

### Automated Manifest Update

After the required pipeline jobs complete, GitHub Actions updates the image tags in:

```text
k8s/jerney.yaml
```

It then commits the manifest change to the repository.

This allows the deployment configuration to reference the newly built application images.

**Pipeline note:** Several linting and security jobs currently use non-blocking settings. These checks provide automated findings, but a successful workflow does not guarantee that all vulnerabilities or configuration issues have been eliminated.

## 🔄 GitOps with Argo CD

Argo CD was configured to monitor the GitHub repository and deploy Kubernetes manifests.

### GitOps Configuration

| Setting | Value |
|---|---|
| Repository | `kalim-patel/Jerney` |
| Branch | `devops` |
| Manifest Path | `k8s/` |
| Kubernetes Namespace | `jerney` |
| Application | `jerney` |

### Deployment Flow

1. A developer pushes an application change to GitHub.
2. GitHub Actions builds and scans the application images.
3. Updated image tags are committed to the Kubernetes manifest.
4. Argo CD detects the repository change.
5. Argo CD synchronizes the Kubernetes configuration.
6. Kubernetes updates the application workloads.

During the project demonstration, Argo CD reported the application as **Synced** and **Healthy**, and the updated application was verified running on EKS.

## 📡 Backend API Endpoints

| Method | Endpoint | Description |
|---|---|---|
| GET | `/api/health` | API health check |
| GET | `/api/posts` | Retrieve all posts |
| GET | `/api/posts/:id` | Retrieve a post with comments |
| POST | `/api/posts` | Create a post |
| PUT | `/api/posts/:id` | Update a post |
| DELETE | `/api/posts/:id` | Delete a post |
| GET | `/api/comments/post/:postId` | Retrieve comments for a post |
| POST | `/api/comments` | Create a comment |
| DELETE | `/api/comments/:id` | Delete a comment |

## 📁 Project Structure

```text
Jerney/
│
├── .github/
│   └── workflows/
│       └── ci-cd.yml              # GitHub Actions CI/CD pipeline
│
├── backend/
│   ├── src/
│   │   ├── routes/                # API routes
│   │   ├── db.js                  # PostgreSQL connection
│   │   └── index.js               # Backend entry point
│   ├── Dockerfile
│   └── package.json
│
├── frontend/
│   ├── src/                       # React application
│   ├── Dockerfile
│   ├── nginx.conf
│   └── package.json
│
├── terraform/
│   ├── main.tf                    # VPC and EKS infrastructure
│   ├── variables.tf
│   ├── outputs.tf
│   ├── provider.tf
│   └── terraform.tfvars
│
├── k8s/
│   └── jerney.yaml                # Kubernetes resources
│
├── deploy/                        # Supporting deployment files
│
├── .checkov.yaml                  # Checkov configuration
├── docker-compose.yml             # Local container orchestration
└── README.md
```

## 🛠️ Technology Stack

| Category | Technologies |
|---|---|
| Cloud | AWS |
| Infrastructure as Code | Terraform |
| Containers | Docker, Docker Compose |
| Container Orchestration | Kubernetes, Amazon EKS Auto Mode |
| CI/CD | GitHub Actions |
| Container Registry | GitHub Container Registry |
| GitOps | Argo CD |
| Security Scanning | Trivy, Checkov, npm audit |
| Dockerfile Analysis | Hadolint |
| Web Server | Nginx |
| Frontend | React, Vite |
| Backend | Node.js, Express |
| Database | PostgreSQL |
| Version Control | Git, GitHub |

## ⚠️ Demonstration and Security Notes

- The AWS infrastructure used for the demonstration has been deleted. The repository retains the implementation files; recreating the environment requires provisioning AWS resources again.
- Terraform enables public and private EKS API endpoint access. Review and restrict public endpoint CIDRs before recreating the cluster.
- The Terraform configuration uses a single NAT Gateway and the database deployment uses one replica. This is a learning environment, not a highly available production architecture.
- The checked-in Kubernetes demo Secret uses base64 encoding. Base64 is not encryption; use a managed secret-delivery solution for real deployments.
- Review all demo credentials and configuration values before using the project outside a local learning environment.
- AWS resources such as EKS, NAT Gateway, EBS, and CloudWatch can incur charges when provisioned.

## 🎯 What I Learned

Through this project, I gained practical experience in:

- Provisioning AWS infrastructure using Terraform.
- Working with Amazon EKS and Kubernetes.
- Building and managing Docker images.
- Creating multi-stage CI/CD pipelines with GitHub Actions.
- Integrating automated security and configuration checks.
- Publishing images to GitHub Container Registry.
- Implementing GitOps workflows using Argo CD.
- Troubleshooting application deployments and Kubernetes workloads.
- Understanding the complete flow from source-code changes to application deployment.

## 🙏 Acknowledgement

The original Jerney application and learning resource were created by [Ravi Veeramalla](https://github.com/iam-veeramalla).

This repository is based on the original project, with the DevSecOps infrastructure, containerization, CI/CD, security scanning, and GitOps implementation developed as part of my hands-on learning.

---

**Repository:** [Kalim Patel — Jerney](https://github.com/kalim-patel/Jerney)

**DevSecOps Branch:** [View implementation](https://github.com/kalim-patel/Jerney/tree/devops)

