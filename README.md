# AKS SRE Lab

A Terraform-based Azure Kubernetes Service (AKS) lab environment built for hands-on SRE practice. Deploys a single-node AKS cluster with integrated Log Analytics monitoring, designed for cost-conscious learning on an Azure student subscription.

## Architecture

```
┌─────────────────────────────────────────┐
│           Azure Resource Group          │
│                                         │
│  ┌─────────────────┐  ┌──────────────┐  │
│  │   AKS Cluster   │  │     Log      │  │
│  │                 │  │  Analytics   │  │
│  │  Control Plane  │  │  Workspace   │  │
│  │  (free/managed) │  │              │  │
│  │                 │  │  Container   │  │
│  │  Node Pool      │──│  Insights    │  │
│  │  Standard_D2s_v3│  │  (OMS Agent) │  │
│  └─────────────────┘  └──────────────┘  │
└─────────────────────────────────────────┘
```

## What Gets Deployed

| Resource | Purpose | Cost |
|----------|---------|------|
| AKS Cluster (control plane) | Managed Kubernetes API server, scheduler, etcd | Free |
| AKS Node Pool (Standard_D2s_v3) | Single worker node running workloads | ~$70/month |
| Log Analytics Workspace | Centralized logging and monitoring via KQL | Free up to 5GB/month |
| Container Insights (OMS Agent) | Ships cluster logs and metrics to Log Analytics | Free up to 5GB/month |

> **Cost tip:** Always run `terraform destroy` when not actively using the lab. The node VM is the only billable resource.

## Prerequisites

- [Azure CLI](https://docs.microsoft.com/en-us/cli/azure/install-azure-cli) v2.35.0+
- [Terraform](https://developer.hashicorp.com/terraform/install) v1.0.0+
- [kubectl](https://kubernetes.io/docs/tasks/tools/) v1.25.0+
- Azure subscription with AKS and Log Analytics permissions

## Project Structure

```
terraform/
├── modules/
│   ├── aks/
│   │   ├── main.tf          # AKS cluster and resource group
│   │   ├── variables.tf
│   │   └── outputs.tf
│   └── monitoring/
│       ├── main.tf          # Log Analytics workspace
│       ├── variables.tf
│       └── outputs.tf
└── environments/
    └── dev/
        ├── main.tf          # Root module, wires everything together
        ├── variables.tf
        ├── outputs.tf
        ├── terraform.tfvars         # Your values (gitignored)
        └── terraform.tfvars.example # Template for required variables
```

## Getting Started

### 1. Clone the repo

```bash
git clone https://github.com/your-username/aks-sre-lab.git
cd aks-sre-lab
```

### 2. Authenticate to Azure

```bash
az login
az account show  # Confirm you're on the right subscription
```

### 3. Configure variables

```bash
cp terraform/environments/dev/terraform.tfvars.example terraform/environments/dev/terraform.tfvars
```

Edit `terraform.tfvars` with your values:

```hcl
subscription_id = "your-azure-subscription-id"
resource_group  = "rg-aks-sre-lab"
location        = "eastus2"
cluster_name    = "aks-sre-lab"
node_count      = 1
vm_size         = "Standard_D2s_v3"
```

### 4. Deploy

```bash
cd terraform/environments/dev
terraform init
terraform plan
terraform apply
```

### 5. Connect kubectl

```bash
az aks get-credentials --resource-group rg-aks-sre-lab --name aks-sre-lab
kubectl get nodes
```

## SRE Practice Scenarios

### Deploy a workload and simulate an incident

```bash
# Deploy nginx
kubectl create deployment nginx --image=nginx
kubectl expose deployment nginx --port=80 --type=ClusterIP

# Simulate a CrashLoopBackOff
kubectl run crashloop --image=busybox --restart=Always -- /bin/sh -c "exit 1"

# Observe pod status
kubectl get pods
```

### Investigate with KQL in Log Analytics

Navigate to **Azure Portal → Log Analytics workspaces → aks-sre-lab-logs → Logs**

**Identify crashing pods:**
```kusto
KubePodInventory
| where Namespace == "default"
| project TimeGenerated, Name, PodStatus, ContainerStatus, ContainerStatusReason, PodRestartCount, ContainerRestartCount
| order by ContainerRestartCount desc
```

**Trace incident timeline:**
```kusto
KubePodInventory
| where Name == "crashloop"
| project TimeGenerated, PodStatus, ContainerStatus, ContainerStatusReason, ContainerRestartCount
| order by TimeGenerated desc
```

**Check node health over time:**
```kusto
KubeNodeInventory
| project TimeGenerated, Computer, Status, KubeletVersion
| order by TimeGenerated desc
```

**Search container logs for errors:**
```kusto
ContainerLog
| where LogEntry contains "error" or LogEntry contains "failed"
| project TimeGenerated, ContainerID, LogEntrySource, LogEntry
| order by TimeGenerated desc
```

## Teardown

Always destroy when done to avoid unnecessary charges:

```bash
cd terraform/environments/dev
terraform destroy
```

## Key Concepts Demonstrated

- **Infrastructure as Code** - reusable Terraform modules with separated environments
- **Managed Kubernetes** - AKS control plane lifecycle managed by Azure
- **Observability** - Container Insights + Log Analytics for cluster monitoring
- **Incident Investigation** - KQL queries to diagnose CrashLoopBackOff and node health
- **Cost-conscious architecture** - minimal footprint with destroy/redeploy workflow
- **Security** - System Assigned Managed Identity instead of stored credentials

## Notes on Azure Student Subscriptions

Azure for Students restricts available VM sizes and regions. This lab uses `Standard_D2s_v3` in `eastus2` which is confirmed to work within student subscription policy constraints. The B-series burstable VMs are not available on student subscriptions despite being listed in some Azure documentation.