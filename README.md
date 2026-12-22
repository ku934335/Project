# Project 3: Build, push and deploy an app to AKS

Tools: Terraform, Docker, Azure Container Registry (ACR), Azure Kubernetes Service (AKS), Azure DevOps pipeline.

## What this project does

A developer pushes code to Git. The pipeline then:

1. **Infra stage:** Terraform creates the resource group, ACR and AKS (state is stored in a storage account).
2. **Build stage:** Docker builds the image, tags it with the build ID, and pushes it to ACR.
3. **Deploy stage:** kubectl applies the Kubernetes files. AKS pulls the image from ACR (AcrPull role) and the app gets a public IP.

## Folder structure

```
project3/
├── app/
│   ├── index.html            small web page
│   └── Dockerfile            builds the image
├── terraform/
│   ├── providers.tf          azurerm provider + remote state backend
│   ├── variables.tf          variable declarations
│   ├── main.tf               RG, ACR, AKS, AcrPull role
│   ├── terraform.tfvars      variable values
│   └── outputs.tf            names to show after apply
├── k8s/
│   ├── deployment.yaml       runs 2 pods
│   └── service.yaml          LoadBalancer gives a public IP
├── azure-pipelines.yml       the 3-stage pipeline
└── README.md
```

---

## Step by step

### Step 1: Test the app and Docker image on your laptop

Why: make sure the app and Dockerfile work before adding Azure.

```bash
cd app
docker build -t myapp:1 .
docker run -d -p 8080:80 myapp:1
docker ps
```

Open http://localhost:8080. You should see "Hello from AKS!". Stop it with `docker stop <container-id>`.

### Step 2: Create the storage account for Terraform state (one time)

Why: Terraform keeps its state file here, so the pipeline and your laptop share the same state.

```bash
az group create -n rg-tfstate -l centralindia
az storage account create -n sttfstate12345 -g rg-tfstate -l centralindia --sku Standard_LRS
az storage container create -n tfstate --account-name sttfstate12345
```

Use your own unique storage account name, and put the same names in `terraform/providers.tf`.

### Step 3: Change the values in terraform.tfvars

Why: ACR names must be unique in all of Azure.

Edit `acr_name` (letters and numbers only). Use the same ACR name in `azure-pipelines.yml`.

### Step 4: Run Terraform on your laptop first (optional but recommended)

Why: catch errors early, before the pipeline.

```bash
az login
cd terraform
terraform init
terraform plan
terraform apply
```

This creates the resource group, ACR, AKS and the AcrPull role. AKS takes about 5 to 10 minutes.

If you do this step, the pipeline's Terraform stage will simply show "no changes" later.

### Step 5: Push the project to Git

Why: the pipeline reads the code from the repo.

```bash
git init
git add .
git commit -m "Project 3 initial"
git remote add origin <your-repo-url>
git push -u origin main
```

### Step 6: Create the Azure DevOps service connection

Why: the pipeline needs permission to talk to Azure.

1. Azure DevOps, then Project settings, then Service connections, then New, then **Azure Resource Manager**.
2. Name it `sc-azure-arm` (same as in the pipeline file).
3. Give its identity these roles:
   - **Contributor** on the subscription (creates resources).
   - **Storage Blob Data Contributor** on the tfstate storage account (reads and writes state).
   - **User Access Administrator** (or Owner) on the resource group or subscription. This is needed because Terraform creates a role assignment (AcrPull). **Contributor alone cannot create role assignments**, and the apply will fail with an authorization error.

### Step 7: Create the pipeline

1. Pipelines, then New pipeline, then choose your repo.
2. Choose "Existing Azure Pipelines YAML file" and select `azure-pipelines.yml`.
3. Run it.

### Step 8: Check the result

The Deploy stage prints the pods and the service. Wait for the `EXTERNAL-IP` of `web-svc`, then open it in a browser:

```bash
az aks get-credentials -g rg-project3 -n aks-project3
kubectl get pods
kubectl get svc web-svc
```

### Step 9: Make a change and watch the pipeline

Edit `app/index.html` (for example change "Version: 1" to "Version: 2"), commit and push. The pipeline builds a new image with a new tag and rolls it out with no downtime.

---

## What to say in the interview

"I built an end-to-end project. Terraform creates the resource group, ACR and AKS, with the state in a storage account. When code is pushed to Git, the Azure DevOps pipeline builds the Docker image, tags it with the build ID and pushes it to ACR. Then it deploys the Kubernetes deployment and service to AKS. AKS pulls the image because its identity has the AcrPull role on the registry, and the service gives a public IP through a load balancer."

## Common errors and fixes

| Error | Likely cause | Fix |
|---|---|---|
| `AuthorizationFailed` on role assignment | Service connection identity cannot create role assignments | Give User Access Administrator or Owner |
| `ImagePullBackOff` on a pod | Wrong image name or tag, or AcrPull missing | Check the image path and the role assignment |
| ACR name error | Name not unique or has dashes | Use lowercase letters and numbers only |
| Backend init error | State storage account or container missing | Do Step 2 and check names in providers.tf |
| `EXTERNAL-IP` stays `<pending>` | Load balancer still being created | Wait a few minutes, run `kubectl get svc` again |

## Ideas to extend (optional)

- Add an Ingress and an Ingress controller (NGINX).
- Add a ConfigMap for app settings.
- Add an HPA: `kubectl autoscale deployment web --cpu-percent=50 --min=2 --max=5`
- Add an architecture diagram image to this README.
