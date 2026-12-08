# ShopOps - Blameless Post-Mortem

**Project:** DevOps & AWS Cloud Mini-Project - ShopOps

**Environment:** AWS Academy Learner Lab

**Scope:** Terraform infrastructure, Kubernetes application deployment, and FinOps

**Incident review:** Project implementation

## 1. Summary

During the implementation of ShopOps, we encountered three challenges that affected the project workflow: incompatibilities between the Terraform EKS module and AWS Academy IAM restrictions, temporary Helm/EKS API timeouts during Catalog deployment, and an AWS credit-usage alert received during the project.

These incidents were related to the constraints of the learning environment, interactions between infrastructure components, and the need to monitor cloud resource consumption. They provided useful lessons about designing reliable and cost-conscious cloud deployments.

## 2. What happened?

**Incident 1 - Terraform and AWS Academy IAM restrictions**

The Terraform EKS module encountered compatibility problems with the restricted IAM permissions available in AWS Academy. The module's assumptions about the permissions required for infrastructure provisioning did not fully match the capabilities of the provided `LabRole`. This complicated the deployment process and required additional investigation and adaptation of the Terraform configuration.

**Incident 2 - Temporary Helm/EKS API timeouts**

During the installation of the Catalog service, Helm encountered temporary communication timeouts with the Kubernetes API exposed by EKS. This interrupted the deployment workflow and required additional troubleshooting. The incident highlighted the importance of checking cluster availability and deployment status rather than assuming that every installation failure indicates an application defect.

**Incident 3 - AWS credit-usage alert**

A credit-usage notification was received while the project was in progress. This highlighted the financial constraints of the AWS Academy environment and the possibility that infrastructure resources could consume credits while remaining active. Cost monitoring therefore became an important part of the implementation process.

## 3. Impact

The incidents caused additional troubleshooting and interrupted the planned implementation sequence. Terraform required adaptation, Catalog installation took additional effort, and the credit notification reinforced the need to monitor resource consumption. They also demonstrated that successful configuration or resource creation alone does not guarantee a healthy deployment.

## 4. Contributing factors

- AWS Academy provides a restricted IAM environment rather than unrestricted AWS account permissions.
- The Terraform module was designed with assumptions that did not completely match the available permissions.
- Kubernetes deployments depend on communication with the EKS API, which can experience temporary delays.
- Cloud resources can continue consuming credits if their lifecycle is not actively monitored.

These were environmental and technical constraints, not failures attributable to an individual.

## 5. Lessons learned and preventive actions

| Lesson | Improvement |
|---|---|
| Validate IAM permissions before deployment | Inspect `LabRole` and check module requirements before running Terraform apply. |
| Treat API timeouts carefully | Check EKS connectivity, Helm releases and pod status before retrying installations. |
| Monitor cloud spending continuously | Review AWS budget and credit notifications during implementation. |
| Design for the learning environment | Prefer simpler configurations and avoid unnecessary billable resources. |
| Verify before considering a task complete | Use CLI checks and deployment health tests as evidence. |

## 6. Conclusion

Despite these challenges, the incidents improved our understanding of cloud infrastructure limitations, Kubernetes deployment troubleshooting, and FinOps practices. The main takeaway is that reliable DevOps implementation requires more than deploying services: it also requires validating permissions, monitoring system health, controlling costs, and planning recovery procedures.

The objective of this post-mortem is to improve the process and make future deployments more predictable, secure, and cost-effective - not to assign blame.
