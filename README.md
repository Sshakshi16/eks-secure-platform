# EKS Secure Platform

A security-focused Amazon EKS platform built with Terraform and delivered through GitOps. It combines four CNCF projects (Argo CD, Kyverno, Falco, and Kubernetes NetworkPolicy via the VPC CNI) with Trivy Operator and EKS Pod Identity.

## What it builds

- Runs in the account's **default VPC**. Terraform adds three private subnets and one NAT gateway inside it, so worker nodes have no public IPs.
- EKS cluster (Kubernetes 1.35) with a Spot managed node group, EKS access entries, and managed add-ons (CoreDNS, kube-proxy, VPC CNI with network policy enabled, Pod Identity agent, metrics-server).
- Argo CD, installed by Terraform, then deploys everything else from this repository (app-of-apps):
  - **Kyverno** with four `Enforce` policies: no privileged containers, non-root only, no `latest` tag, memory limits required.
  - **Falco** (eBPF) for runtime threat detection.
  - **Trivy Operator** for continuous vulnerability and misconfiguration reports.
  - **secure-demo**: a hardened workload with a default-deny NetworkPolicy and an IAM role attached through **EKS Pod Identity** (least privilege).

## Architecture

```mermaid
flowchart LR
  Dev[Developer] -->|git push| GH[GitHub repo]
  TF[Terraform] --> NET[Private subnets + NAT in default VPC] --> EKS[EKS cluster]
  TF --> ARGO[Argo CD]
  GH -->|watched by| ARGO
  ARGO --> KYV[Kyverno + policies]
  ARGO --> FAL[Falco]
  ARGO --> TRV[Trivy Operator]
  ARGO --> DEMO[secure-demo]
  DEMO -->|Pod Identity| IAM[IAM role: list S3 buckets only]
```

## Deploy

1. Confirm the GitHub repo URL in `gitops/root-app.yaml`, `gitops/apps/kyverno-policies.yaml` and `gitops/apps/secure-demo.yaml` (`repoURL` is set to `https://github.com/Sshakshi16/eks-secure-platform`). The repository must be public.
2. Build the infrastructure (about 15 to 20 minutes):

```bash
cd terraform
cp terraform.tfvars.example terraform.tfvars   # put your IP in the CIDR
terraform init
terraform apply
```

3. Connect and bootstrap GitOps:

```bash
aws eks update-kubeconfig --name eks-secure-platform --region us-east-1
kubectl apply -f ../gitops/root-app.yaml
kubectl get applications -n argocd
```

## Prove it works

Policy enforcement (every object in the file must be rejected by Kyverno):

```bash
kubectl apply -f examples/violations.yaml
```

Pod Identity and least privilege (S3 list is allowed, EC2 is AccessDenied):

```bash
kubectl logs -n secure-demo deploy/aws-cli-demo
```

Reports and detections:

```bash
kubectl get vulnerabilityreports -A
kubectl get configauditreports -A
kubectl logs -n falco -l app.kubernetes.io/name=falco --tail=20
# trigger a Falco rule:
kubectl exec -n secure-demo deploy/aws-cli-demo -- cat /etc/shadow
```

Argo CD UI: `kubectl -n argocd port-forward svc/argocd-server 8080:443`
Admin password: `kubectl -n argocd get secret argocd-initial-admin-secret -o jsonpath='{.data.password}' | base64 -d`

## Clean up (important, to avoid charges)

```bash
kubectl delete -f gitops/root-app.yaml
cd terraform && terraform destroy
```

Approximate cost while running: EKS control plane about $0.10/hour, NAT gateway about $0.045/hour, plus two Spot nodes. Destroy when you finish.

## Design notes

- Policies apply only to namespaces labeled `security-baseline=enforced`, so system namespaces are not affected.
- Argo CD sync waves install Kyverno first, then its policies, then the workloads.
- Nodes sit in private subnets behind a NAT gateway. The default VPC's own subnets stay untouched.

## Roadmap

- Karpenter for node autoscaling
- Image signature verification with Kyverno and Cosign
- OpenTelemetry collector and Grafana dashboards
