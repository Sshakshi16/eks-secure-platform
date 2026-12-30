# EKS Pod Identity: gives one Kubernetes ServiceAccount a narrowly scoped IAM role.
# No node-wide instance profile permissions and no static keys inside pods.
data "aws_iam_policy_document" "pod_assume" {
  statement {
    actions = ["sts:AssumeRole", "sts:TagSession"]
    principals {
      type        = "Service"
      identifiers = ["pods.eks.amazonaws.com"]
    }
  }
}

resource "aws_iam_role" "demo_reader" {
  name               = "${var.cluster_name}-demo-reader"
  assume_role_policy = data.aws_iam_policy_document.pod_assume.json
}

# Least privilege: the demo pod may only list S3 buckets. Everything else is denied.
data "aws_iam_policy_document" "demo_reader" {
  statement {
    actions   = ["s3:ListAllMyBuckets"]
    resources = ["*"]
  }
}

resource "aws_iam_role_policy" "demo_reader" {
  name   = "list-buckets-only"
  role   = aws_iam_role.demo_reader.id
  policy = data.aws_iam_policy_document.demo_reader.json
}

resource "aws_eks_pod_identity_association" "demo_reader" {
  cluster_name    = module.eks.cluster_name
  namespace       = "secure-demo"
  service_account = "s3-reader"
  role_arn        = aws_iam_role.demo_reader.arn
}
