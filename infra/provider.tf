# -------------------------------------------------------
# FILE: infra/provider.tf
# PURPOSE: Configure AWS provider AND set up S3 backend
#
# This is the main Terraform settings file for infra/
# -------------------------------------------------------

# "terraform" block = global settings for Terraform itself
terraform {

  # "required_version" = minimum Terraform version needed to run this code
  # ">= 1.10.0" is required because:
  #   Native S3 state locking (use_lockfile = true) was added in Terraform 1.10.0
  #   If someone tries to run this with an older version, Terraform will error
  #   and tell them to upgrade — instead of silently running without locking
  required_version = ">= 1.10.0"

  # "backend" block = WHERE to store the Terraform state file
  # "s3" = store state in Amazon S3
  # NOTE: actual values come from backend.hcl file
  #       because Terraform does not allow variables here
  backend "s3" {
    # Values are injected from backend.hcl when you run:
    # terraform init -backend-config=backend.hcl
  }

  # "required_providers" = list of plugins Terraform needs
  required_providers {

    # "aws" = we need the AWS provider plugin
    aws = {

      # "source" = download from official HashiCorp registry
      source = "hashicorp/aws"

      # "~> 5.0" = use version 5.x only (not 4.x or 6.x)
      version = "~> 5.0"
    }
  }
}

# "provider" block = configure the AWS plugin
provider "aws" {

  # "region" = which AWS region to create all resources in
  # We read this from variables.tf so it can be changed easily
  region = var.aws_region

  # "default_tags" = automatically add these tags to EVERY resource
  # So you don't have to repeat tags in every resource block
  default_tags {
    tags = {
      # Every resource will automatically get these tags
      ManagedBy   = "Terraform"                # tells team: don't touch manually
      Project     = "terraform-drift-lab"      # which project owns this
      Environment = var.environment            # dev, staging, prod etc
    }
  }
}
