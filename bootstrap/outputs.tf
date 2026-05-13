# -------------------------------------------------------
# FILE: bootstrap/outputs.tf
# PURPOSE: Print useful information after "terraform apply" runs
#
# "output" = like a print statement at the end
# After apply finishes, Terraform shows these values in the terminal
# -------------------------------------------------------

# "output" block = show this value after apply
# "bucket_name" = name we give to this output (used to reference it)
output "bucket_name" {

  # "description" = explain what this output means (good practice)
  description = "The name of the S3 bucket that stores Terraform state files"

  # "value" = what to actually show
  # "aws_s3_bucket.terraform_state.bucket" means:
  #   - look at resource named "aws_s3_bucket"
  #   - find the one we called "terraform_state"
  #   - get its "bucket" attribute (the real bucket name)
  value = aws_s3_bucket.terraform_state.bucket
}

# Second output: show the full AWS ARN (unique ID) of the bucket
# ARN = Amazon Resource Name = unique address for every AWS resource
output "bucket_arn" {

  description = "The ARN (Amazon Resource Name) of the S3 state bucket"

  # ".arn" = get the ARN attribute from the created bucket
  value = aws_s3_bucket.terraform_state.arn
}

# Third output: remind user what region the bucket is in
output "bucket_region" {

  description = "The AWS region where the state bucket was created"

  # ".region" = get the region from the created bucket
  value = aws_s3_bucket.terraform_state.region
}
