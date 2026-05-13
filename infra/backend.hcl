# -------------------------------------------------------
# FILE: infra/backend.hcl
# PURPOSE: Tell Terraform WHERE to save the state file
#
# WHY SEPARATE FILE?
#   Normally backend config goes inside terraform {} block.
#   But Terraform does NOT allow variables inside backend block.
#   So we put it in a separate .hcl file and pass it during init.
#
# HOW TO USE THIS FILE:
#   terraform init -backend-config=backend.hcl
# -------------------------------------------------------

# "bucket" = name of the S3 bucket to store state file
# This must match the bucket you created in bootstrap/main.tf
bucket = "luvis-terraform-state-drift-lab-2024"

# "key" = the file PATH inside the S3 bucket
# Think of it like: which folder and filename to save state as
# "infra/terraform.tfstate" means:
#   - inside the bucket, create a folder called "infra"
#   - save the state file as "terraform.tfstate" inside that folder
key = "infra/terraform.tfstate"

# "region" = which AWS region the S3 bucket is in
# Must match the region where you created the bucket in bootstrap
region = "ap-south-1"

# "encrypt" = encrypt the state file when saving to S3
# true = yes, encrypt it (extra security layer on top of bucket encryption)
encrypt = true

# "use_lockfile" = enable native S3 state locking
# Requires Terraform >= 1.10.0
# HOW IT WORKS:
#   When you run terraform apply, Terraform creates a .tflock file in S3.
#   If another person tries to run apply at the same time:
#     - Terraform sees the .tflock file already exists
#     - It REFUSES to run and shows: "Error: state file is locked"
#   When apply finishes, the .tflock file is deleted automatically.
# WHY THIS MATTERS:
#   Without locking, two people running apply at the same time
#   can corrupt the state file (both write different versions).
#   Before Terraform 1.10, you needed a separate DynamoDB table for this.
#   Now S3 handles it natively — simpler and cheaper.
use_lockfile = true
