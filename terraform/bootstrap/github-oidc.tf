# IAM role that GitHub Actions assumes to run Terraform (no stored AWS keys)

variable "github_subject" {
  description = "OIDC subject prefix: repo:OWNER@OWNER_ID/REPO@REPO_ID (the format for repos created after July 15, 2026)"
  type        = string
  default     = "repo:Aadhimithirai@98945524/Jerney@1508052196"
}

# Already exists in this account; there can only be one per URL
data "aws_iam_openid_connect_provider" "github" {
  url = "https://token.actions.githubusercontent.com"
}

data "aws_iam_policy_document" "github_trust" {
  statement {
    actions = ["sts:AssumeRoleWithWebIdentity"]

    principals {
      type        = "Federated"
      identifiers = [data.aws_iam_openid_connect_provider.github.arn]
    }

    condition {
      test     = "StringEquals"
      variable = "token.actions.githubusercontent.com:aud"
      values   = ["sts.amazonaws.com"]
    }

    # Only workflows running on main; pull requests and other branches are refused
    condition {
      test     = "StringEquals"
      variable = "token.actions.githubusercontent.com:sub"
      values   = ["${var.github_subject}:ref:refs/heads/main"]
    }
  }
}

resource "aws_iam_role" "github_terraform" {
  name               = "jerney-github-terraform"
  description        = "Assumed by GitHub Actions on main in the Jerney repo to run Terraform"
  assume_role_policy = data.aws_iam_policy_document.github_trust.json
}

# Terraform creates VPC, EKS, KMS and IAM resources, so it needs broad access
resource "aws_iam_role_policy_attachment" "github_terraform_admin" {
  role       = aws_iam_role.github_terraform.name
  policy_arn = "arn:aws:iam::aws:policy/AdministratorAccess"
}

output "github_role_arn" {
  description = "Must match AWS_ROLE_ARN in .github/workflows/terraform.yml"
  value       = aws_iam_role.github_terraform.arn
}
