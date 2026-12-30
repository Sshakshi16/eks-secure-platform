variable "region" {
  description = "AWS region"
  type        = string
  default     = "us-east-1"
}

variable "cluster_name" {
  description = "EKS cluster name"
  type        = string
  default     = "eks-secure-platform"
}

variable "kubernetes_version" {
  description = "EKS Kubernetes version"
  type        = string
  default     = "1.35"
}

variable "private_subnet_cidrs" {
  description = "Private subnets created inside the default VPC (must not overlap existing default subnets 172.31.0.0/20 to 172.31.96.0/20)"
  type        = list(string)
  default     = ["172.31.200.0/24", "172.31.201.0/24", "172.31.202.0/24"]
}

variable "private_subnet_az_ids" {
  description = "AZ IDs for the private subnets. use1-az3 (us-east-1e) is not supported by EKS."
  type        = list(string)
  default     = ["use1-az1", "use1-az2", "use1-az4"]
}

variable "node_instance_types" {
  description = "Instance types for the Spot managed node group"
  type        = list(string)
  default     = ["t3.large", "t3a.large", "m5.large"]
}

variable "node_min_size" {
  type    = number
  default = 2
}

variable "node_max_size" {
  type    = number
  default = 4
}

variable "node_desired_size" {
  type    = number
  default = 2
}

variable "cluster_endpoint_public_access_cidrs" {
  description = "CIDRs allowed to reach the public API endpoint. Restrict to your IP, for example [\"1.2.3.4/32\"]."
  type        = list(string)
  default     = ["0.0.0.0/0"]
}

variable "argocd_chart_version" {
  description = "Argo CD Helm chart version"
  type        = string
  default     = "7.6.12"
}
