terraform {
  required_version = ">= 1.10"

  required_providers {
    aws = {
      source  = "hashicorp/aws"
      version = "~> 5.0"
    }
  }
}

variable "region" {
  description = "AWS region for the state bucket"
  type        = string
  default     = "ap-south-1"
}

variable "bucket_prefix" {
  description = "Start of the bucket name; the AWS account ID is added to make it unique"
  type        = string
  default     = "eks-terraform-state"
}

provider "aws" {
  region = var.region
}

data "aws_caller_identity" "current" {}

resource "aws_s3_bucket" "tf_state" {
  bucket = "${var.bucket_prefix}-${data.aws_caller_identity.current.account_id}"

  # Stops terraform destroy from deleting the state bucket by accident
  lifecycle {
    prevent_destroy = true
  }

  tags = {
    Purpose   = "terraform-state"
    ManagedBy = "terraform"
  }
}

# Keeps old versions of the state file so you can recover from mistakes
resource "aws_s3_bucket_versioning" "tf_state" {
  bucket = aws_s3_bucket.tf_state.id

  versioning_configuration {
    status = "Enabled"
  }
}

resource "aws_s3_bucket_server_side_encryption_configuration" "tf_state" {
  bucket = aws_s3_bucket.tf_state.id

  rule {
    apply_server_side_encryption_by_default {
      sse_algorithm = "AES256"
    }
  }
}

resource "aws_s3_bucket_public_access_block" "tf_state" {
  bucket = aws_s3_bucket.tf_state.id

  block_public_acls       = true
  block_public_policy     = true
  ignore_public_acls      = true
  restrict_public_buckets = true
}

output "state_bucket_name" {
  description = "Use this as the bucket value in the eks backend block"
  value       = aws_s3_bucket.tf_state.bucket
}
