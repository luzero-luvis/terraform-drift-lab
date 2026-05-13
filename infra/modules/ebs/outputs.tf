# -------------------------------------------------------
# FILE: infra/modules/ebs/outputs.tf
# PURPOSE: Return useful values after EBS module runs
# -------------------------------------------------------

# Return the EBS volume ID
output "volume_id" {

  description = "The ID of the EBS data volume - use this to find it in AWS console"

  # "aws_ebs_volume.data.id" = get ID of the volume we created
  # Example value: "vol-0abc123def456"
  value = aws_ebs_volume.data.id
}

# Return the EBS volume ARN
output "volume_arn" {

  description = "The ARN of the EBS data volume"

  # ".arn" = the full Amazon Resource Name of the volume
  value = aws_ebs_volume.data.arn
}


# Return the DLM policy ID
output "dlm_policy_id" {

  description = "The ID of the DLM lifecycle policy managing automated snapshots"

  # Get ID of the DLM lifecycle policy we created in Section 3
  value = aws_dlm_lifecycle_policy.ebs_backup.id
}

# Return the IAM role ARN used by DLM
output "dlm_role_arn" {

  description = "The ARN of the IAM role that DLM uses to take snapshots"

  # Get ARN of the IAM role we created in Section 1
  value = aws_iam_role.dlm_lifecycle.arn
}
