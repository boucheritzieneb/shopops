# ShopOps — DevOps & AWS Cloud Mini-Project

> **Project status:** In progress. This repository documents the target architecture and the planned deployment workflow. Update the deployment status, endpoints, screenshots, and demonstration link only after each component has been deployed and verified.

ShopOps is a cloud-native retail application project based on the AWS Retail Store Sample Application. The project demonstrates how to provision AWS infrastructure with Terraform, deploy microservices to Kubernetes on Amazon EKS, automate delivery with Jenkins, and monitor the environment with Prometheus, Grafana, and AWS monitoring/serverless services.

## Table of contents

- [Project objectives](#project-objectives)
- [Target architecture](#target-architecture)
- [Technology stack](#technology-stack)
- [Repository structure](#repository-structure)
- [Prerequisites](#prerequisites)
- [AWS account preparation](#aws-account-preparation)
- [Infrastructure deployment with Terraform](#infrastructure-deployment-with-terraform)
- [Application deployment](#application-deployment)
- [CI/CD pipeline](#cicd-pipeline)
- [Monitoring and incident automation](#monitoring-and-incident-automation)
- [Validation](#validation)
- [Cleanup](#cleanup)
- [Demonstration video](#demonstration-video)
- [Project status](#project-status)

## Project objectives

The objectives of ShopOps are to:

1. Provision a reproducible AWS environment using Terraform.
2. Create a VPC with public subnets across two Availability Zones.
3. Run the retail microservices on an Amazon EKS cluster.
4. Store container images in Amazon Elastic Container Registry (ECR).
5. Connect the Cart service to Amazon DynamoDB.
6. Automate build, security scanning, image publishing, and deployment with Jenkins and Trivy.
7. Monitor the platform with Prometheus, Grafana, and Amazon CloudWatch.
8. Demonstrate an incident-notification workflow using Amazon SNS, AWS Lambda, DynamoDB, and Amazon S3.

## Target architecture

The following diagram represents the **planned architecture**. It is not a claim that every component has already been deployed.

```mermaid
flowchart TB
    Dev[Developer] -->|Git push / webhook| GitHub[GitHub repository]
    GitHub --> Jenkins[Jenkins on EC2]
    Jenkins --> Build[Docker build]
    Build --> Trivy[Trivy vulnerability scan]
    Trivy -->|Approved image| ECR[Amazon ECR]
    Jenkins -->|kubectl deployment| EKS

    User[Application users] --> LB[UI LoadBalancer]
    LB --> UI[UI microservice]
    subgraph AWS["AWS environment"]
        subgraph VPC["VPC — 10.0.0.0/16"]
            subgraph EKS["Amazon EKS — retail namespace"]
                UI --> Catalog[Catalog service]
                UI --> Cart[Cart service]
                UI --> Orders[Orders service]
                UI --> Checkout[Checkout service]
                Catalog --> MySQL[(MySQL)]
                Cart --> Redis[(Redis)]
                Cart --> DDB[(Amazon DynamoDB — carts)]
            end
        end
        ECR --> EKS
        Prometheus[Prometheus] --> Grafana[Grafana]
        CloudWatch[Amazon CloudWatch alarm] --> SNS[Amazon SNS]
        SNS --> Lambda[AWS Lambda]
        Lambda --> IncidentDB[(DynamoDB incident records)]
        Lambda --> Archive[(S3 incident archive)]
    end
```

### Main architecture components

| Layer | Planned components | Purpose |
|---|---|---|
| Source control | GitHub | Stores application and infrastructure code |
| CI/CD | Jenkins on EC2 | Automates build and deployment |
| Security | Trivy | Scans container images for vulnerabilities |
| Container registry | Amazon ECR | Stores application images |
| Networking | VPC, two public subnets, Internet Gateway | Provides AWS network connectivity |
| Orchestration | Amazon EKS | Runs the Kubernetes microservices |
| Application | UI, Catalog, Cart, Orders, Checkout | Implements the retail application |
| Data | MySQL, Redis, DynamoDB | Supports application data and cart storage |
| Monitoring | Prometheus, Grafana, CloudWatch | Collects and displays operational metrics |
| Incident automation | SNS, Lambda, DynamoDB, S3 | Notifies and records incidents |

The project specification targets two `t3.medium` worker nodes and an EKS cluster. The requested Kubernetes version and the version available in the AWS Academy account must be checked before deployment. Any required version adjustment should be documented here.

## Technology stack

- **Cloud provider:** Amazon Web Services (AWS)
- **Infrastructure as Code:** Terraform
- **Containerization:** Docker
- **Orchestration:** Kubernetes / Amazon EKS
- **Container registry:** Amazon ECR
- **CI/CD:** Jenkins
- **Image security scanning:** Trivy
- **Package management:** Helm
- **Application data:** MySQL, Redis, Amazon DynamoDB
- **Monitoring and visualization:** Prometheus, Grafana, Amazon CloudWatch
- **Serverless and notifications:** AWS Lambda, Amazon SNS
- **Source control:** Git and GitHub

## Repository structure

The repository is based on the AWS Retail Store Sample Application. The Terraform root module selected during the infrastructure preparation is `terraform/eks/minimal`.

```text
shopops/
├── terraform/
│   ├── apprunner/
│   ├── ecs/
│   ├── eks/
│   │   └── minimal/       # Selected Terraform root module
│   └── lib/
│       ├── eks/           # Reusable EKS module
│       └── vpc/           # Reusable VPC module
├── [application directories from the upstream repository]
└── README.md
```

The exact application directories may differ depending on the checked-out version of the upstream repository. Keep this tree synchronized with the actual repository rather than adding directories that do not exist.

## Prerequisites

Install and verify the following tools on the workstation:

- Git
- AWS CLI v2
- Terraform
- Docker
- `kubectl`
- Helm
- Java (required for the planned Jenkins setup)

Check the installed versions:

```powershell
git --version
aws --version
terraform version
docker --version
kubectl version --client
helm version
java -version
```

You also need:

- Access to an AWS Academy Learner Lab account.
- Permission to use the provided `LabRole`.
- Access to the GitHub repository.
- An active Learner Lab session before running AWS commands.

## AWS account preparation

The project uses the `us-east-1` region in the current setup.

Configure the AWS CLI using the temporary credentials supplied by the AWS Academy Learner Lab. Do not commit access keys, secret keys, session tokens, kubeconfig files, or other credentials to GitHub.

Verify the active identity and region:

```powershell
aws sts get-caller-identity
aws configure get region
aws iam get-role --role-name LabRole
```

The project preparation also includes a monthly AWS budget with a USD 10 limit.

### Terraform remote state

The Terraform state bucket created for this project is:

```text
shopops-terraform-state-902451943028
```

The bucket was configured with versioning, default encryption, and public-access blocking. A DynamoDB table was also created for Terraform state locking. Confirm the actual table name and backend configuration in the AWS account and Terraform files before using them.

Terraform state can contain sensitive infrastructure information. Do not commit state files or backend credentials to the repository.

## Infrastructure deployment with Terraform

Run the following commands from the repository root in PowerShell:

```powershell
cd C:\ShopOps\shopops
cd .\terraform\eks\minimal
```

Review the Terraform configuration and confirm that the backend, region, VPC settings, EKS version, IAM role, and worker-node configuration match the project requirements.

After the remote backend configuration has been added and its values verified, initialize Terraform:

```powershell
terraform init
```

Format and validate the configuration:

```powershell
terraform fmt -recursive
terraform validate
```

Review the proposed infrastructure changes:

```powershell
terraform plan -out=tfplan
terraform show tfplan
```

Only apply the plan after reviewing it and confirming that it does not create unexpected resources or incur unnecessary costs:

```powershell
terraform apply tfplan
```

The target infrastructure includes:

- A VPC with CIDR `10.0.0.0/16`.
- Two public subnets in separate Availability Zones.
- An Internet Gateway and public routing.
- No NAT Gateway, in order to avoid its additional hourly and data-processing charges.
- Amazon ECR repositories for the application images.
- An Amazon EKS cluster using the AWS Academy-compatible IAM role.
- Two worker nodes with the target instance type `t3.medium`.
- The AWS EBS CSI driver add-on.

**Important:** The backend configuration and infrastructure deployment were still pending at the last recorded project checkpoint. Do not run the commands above as if the infrastructure were already configured. First complete and review the Terraform configuration.

## Application deployment

After the EKS cluster is deployed, configure `kubectl` to connect to it. Replace the cluster name with the actual Terraform output:

```powershell
aws eks update-kubeconfig --region us-east-1 --name <EKS_CLUSTER_NAME>
kubectl get nodes
```

Create the application namespace:

```powershell
kubectl create namespace retail
```

Deploy the five application services using the Kubernetes manifests selected for the project:

- UI
- Catalog
- Cart
- Orders
- Checkout

Deploy the required supporting data services and configure the Cart service to use the project DynamoDB table.

Check the deployment:

```powershell
kubectl get pods -n retail
kubectl get services -n retail
kubectl get deployments -n retail
```

The UI Kubernetes Service is intended to use type `LoadBalancer`. Once its external address is assigned, retrieve it with:

```powershell
kubectl get service -n retail
```

Use the actual external address shown by Kubernetes to test the application.

## CI/CD pipeline

The planned CI/CD workflow is:

1. A developer pushes a change to GitHub.
2. A GitHub webhook triggers Jenkins.
3. Jenkins builds the Docker image.
4. Trivy scans the image for vulnerabilities.
5. Approved images are pushed to Amazon ECR.
6. Jenkins deploys the updated application to EKS using `kubectl`.

Jenkins is planned to run on an EC2 `t3.small` instance and use an IAM instance role for AWS access. Static AWS access keys must not be stored in the Jenkinsfile or repository.

## Monitoring and incident automation

The monitoring environment is planned to include:

- Prometheus for metric collection.
- Grafana for dashboards and visualization.
- Persistent storage backed by EBS `gp3`.
- Amazon CloudWatch for AWS monitoring and alarms.

The planned incident workflow is:

```mermaid
flowchart TD
    Alarm[CloudWatch CPU alarm] --> Topic[Amazon SNS]
    Topic --> Function[AWS Lambda — Python]
    Function --> Table[(DynamoDB incident records)]
    Function --> Bucket[(S3 JSON incident archive)]
```

The workflow should be tested by triggering a controlled alarm and verifying the SNS notification, Lambda execution, DynamoDB record, and S3 archive.

## Validation

Use the following checks after the corresponding components have been deployed.

### Terraform

```powershell
terraform fmt -check -recursive
terraform validate
terraform plan
```

### Kubernetes

```powershell
kubectl get nodes
kubectl get pods -A
kubectl get services -A
kubectl get deployments -n retail
```

### Application and data

- Open the UI using the LoadBalancer external address.
- Test communication between the microservices.
- Test Cart operations and verify that cart data is stored in DynamoDB.

### CI/CD and monitoring

- Trigger a Jenkins build through a GitHub push.
- Verify the Docker build and Trivy scan results.
- Verify that the image is available in ECR.
- Verify the deployment update in EKS.
- Open the Prometheus and Grafana interfaces.
- Test the CloudWatch → SNS → Lambda incident workflow.
- Verify the incident record in DynamoDB and JSON archive in S3.

Record the results and add screenshots to the project documentation only after the checks have actually passed.

## Cleanup

AWS resources may continue to incur charges while they exist. After the demonstration and validation, inspect the resources and remove only those created for this project and no longer needed.

If the infrastructure is managed by Terraform, review the destruction plan before proceeding:

```powershell
terraform plan -destroy
```

Only after confirming every resource in the plan is safe to remove:

```powershell
terraform destroy
```

Do not delete the Terraform state bucket or lock table before the infrastructure has been safely destroyed and the state is no longer needed. Also check for resources created outside Terraform, such as manually created resources or retained storage.

## Demonstration video

**Project demonstration:** [Add the public or accessible demonstration video URL here]

The video should show the project architecture, infrastructure, application running on EKS, CI/CD pipeline, security scan, monitoring dashboards, and incident automation. Replace this placeholder with the actual video URL before submitting the project.

## Project status

Update this table as implementation progresses. A task should be marked complete only after it has been tested.

| Project component | Status at last recorded checkpoint |
|---|---|
| Repository and development tools | Prepared |
| AWS Academy credentials and `LabRole` | Verified during preparation |
| USD 10 monthly budget | Created; notification still needs verification |
| Terraform state S3 bucket | Created and configured |
| DynamoDB Terraform lock table | Created; backend integration pending |
| Terraform remote backend | Pending |
| VPC and EKS infrastructure | Not yet deployed |
| ECR repositories and EBS CSI driver | Pending |
| Retail microservices and DynamoDB integration | Pending |
| Jenkins and Trivy pipeline | Pending |
| Prometheus, Grafana, and CloudWatch | Pending |
| SNS, Lambda, and incident storage | Pending |
| End-to-end tests and demonstration video | Pending |

---

## Notes

- This project is developed in an AWS Academy Learner Lab environment. Available permissions, service quotas, session duration, and supported EKS versions may differ from a standard AWS account.
- Never publish AWS credentials, Terraform state, private keys, passwords, or sensitive configuration files.
- Record any differences between the professor's requested architecture and the resources supported by the Learner Lab.
- Replace planned or pending descriptions with verified deployment details as the project progresses.
