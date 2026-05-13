# -------------------------------------------------------
# FILE: bootstrap/main.tf
# PURPOSE: Create the S3 bucket that will store Terraform state
#
# WHY THIS FILE EXISTS:
#   Terraform saves a "state file" that remembers what it created.
#   We want to store that file in AWS S3 (not on our laptop).
#   But S3 bucket must exist BEFORE we can use it as backend.
#   So we create the bucket here FIRST, then use it in infra/ folder.
# -------------------------------------------------------

# "resource" = "Hey Terraform, CREATE this thing in AWS"
# "aws_s3_bucket" = the type of thing to create (S3 bucket)
# "terraform_state" = our nickname for this bucket inside Terraform code
#                     (this is NOT the real bucket name, just a label we use)
resource "aws_s3_bucket" "terraform_state" {

  # "bucket" = the REAL name of the S3 bucket in AWS
  # IMPORTANT: S3 bucket names must be unique across ALL of AWS worldwide
  # Change "your-name" to something unique like your name + numbers
  # Example: "jos-terraform-state-2024-mumbai"
  bucket = "luvis-terraform-state-drift-lab-2024"

  # "tags" = labels you stick on AWS resources (like sticky notes)
  # Useful for finding resources, billing reports, or knowing who owns what
  tags = {
    # "Name" tag = human-friendly name shown in AWS console
    Name = "Terraform State Bucket"

    # "ManagedBy" tag = tells everyone this was created by Terraform
    ManagedBy = "Terraform"

    # "Project" tag = which project this belongs to
    Project = "terraform-drift-lab"
  }
}

# -------------------------------------------------------
# ENABLE VERSIONING ON THE S3 BUCKET
# Versioning = S3 keeps old copies of your state file
# So if state file gets corrupted, you can go back to old version
# Think of it like "undo history" for your state file
# -------------------------------------------------------
resource "aws_s3_bucket_versioning" "terraform_state" {

  # "bucket" = which bucket to enable versioning on
  # "aws_s3_bucket.terraform_state.id" = get the ID of the bucket we created above
  # Terraform automatically knows to create the bucket FIRST before this
  bucket = aws_s3_bucket.terraform_state.id

  # "versioning_configuration" = settings for versioning
  versioning_configuration {

    # "status" = turn versioning ON
    # "Enabled" = yes, keep old versions of files
    status = "Enabled"
  }
}

# -------------------------------------------------------
# BLOCK ALL PUBLIC ACCESS TO THE BUCKET
# State files contain sensitive data (IP addresses, resource IDs, etc.)
# We NEVER want this file to be public on the internet
# -------------------------------------------------------
resource "aws_s3_bucket_public_access_block" "terraform_state" {

  # "bucket" = which bucket to apply these rules to
  bucket = aws_s3_bucket.terraform_state.id

  # "block_public_acls" = block any attempt to make files public via ACL rules
  # true = YES, block it
  block_public_acls = true

  # "block_public_policy" = block any bucket policy that allows public access
  block_public_policy = true

  # "ignore_public_acls" = ignore any existing public ACL rules
  ignore_public_acls = true

  # "restrict_public_buckets" = restrict all public bucket access
  restrict_public_buckets = true
}

# -------------------------------------------------------
# ENABLE ENCRYPTION ON THE BUCKET
# Encrypts all files stored in this bucket
# So even if someone gets access to bucket, data is unreadable without key
# -------------------------------------------------------
resource "aws_s3_bucket_server_side_encryption_configuration" "terraform_state" {

  # "bucket" = which bucket to encrypt
  bucket = aws_s3_bucket.terraform_state.id

  # "rule" = the encryption rule to apply
  rule {

    # "apply_server_side_encryption_by_default" = auto-encrypt everything saved here
    apply_server_side_encryption_by_default {

      # "sse_algorithm" = which encryption method to use
      # "AES256" = standard strong encryption (256-bit key)
      sse_algorithm = "AES256"
    }
  }
}
