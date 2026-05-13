# -------------------------------------------------------
# FILE: bootstrap/provider.tf
# PURPOSE: Tell Terraform which cloud to talk to (AWS)
# RUN THIS FIRST before infra/ folder
# -------------------------------------------------------

# "terraform" block = settings for Terraform itself
terraform {

  # "required_providers" = list of cloud plugins Terraform needs to download
  required_providers {

    # "aws" = we are using the AWS plugin (called a provider)
    aws = {

      # "source" = where to download the AWS plugin from
      # "hashicorp/aws" means: download from official HashiCorp registry
      source = "hashicorp/aws"

      # "version" = which version of the AWS plugin to use
      # "~> 5.0" means: use version 5.x (any minor update is fine)
      version = "~> 5.0"
    }
  }
}

# "provider" block = configure the AWS plugin we declared above
provider "aws" {

  # "region" = which AWS data center location to create resources in
  # "ap-south-1" = Mumbai, India
  # Change this to your closest region if needed
  region = "ap-south-1"
}
