# -------------------------------------------------------
# FILE: infra/modules/ebs/variables.tf
# PURPOSE: Define what inputs the EBS module expects
# -------------------------------------------------------

# -------------------------------------------------------
# VARIABLE: snapshot_id
# When provided, EBS volume is created FROM this snapshot
# instead of a blank empty disk.
# All data from the snapshot is restored automatically.
# -------------------------------------------------------
variable "snapshot_id" {

  description = "Snapshot ID to restore from - leave empty for a fresh blank volume"

  type = string

  # "null" = no snapshot, create a blank volume (default behaviour)
  # Set this to "snap-0abc123..." to restore from a snapshot
  default = null
}

# -------------------------------------------------------
# VARIABLE: aws_region
# Needed by the pre-destroy snapshot CLI command
# -------------------------------------------------------
variable "aws_region" {

  description = "AWS region — used in the pre-destroy snapshot command to target correct region"

  type = string
}

# -------------------------------------------------------
# VARIABLE: instance_id
# Which EC2 instance to attach the EBS volume to
# -------------------------------------------------------
variable "instance_id" {

  description = "EC2 instance ID to attach the EBS volume to - comes from ec2 module output"

  # "string" = text value like "i-0abc123def456"
  type = string
}

# -------------------------------------------------------
# VARIABLE: availability_zone
# EBS volume MUST be in the same AZ as the EC2 instance
# You cannot attach a volume from a different AZ
# -------------------------------------------------------
variable "availability_zone" {

  description = "Availability zone where EC2 lives - EBS must be in the exact same AZ"

  # Example value: "ap-south-1a"
  type = string
}

# -------------------------------------------------------
# VARIABLE: volume_size
# How many GB of storage for the EBS volume
# -------------------------------------------------------
variable "volume_size" {

  description = "Size of the EBS data volume in GB"

  # "number" = a number value, not text
  type = number

  # 20 GB default - change to whatever your app needs
  default = 20
}

# -------------------------------------------------------
# VARIABLE: project_name
# Used for naming and tagging all resources
# -------------------------------------------------------
variable "project_name" {

  description = "Project name prefix used for naming EBS volume, DLM policy, and IAM role"

  type = string
}

# -------------------------------------------------------
# VARIABLE: environment
# Which environment this is (dev, staging, prod)
# -------------------------------------------------------
variable "environment" {

  description = "Environment name for tagging resources"

  type = string

  default = "dev"
}

# -------------------------------------------------------
# VARIABLE: hourly_retain_count
# How many hourly snapshots to keep before deleting old ones
# -------------------------------------------------------
variable "hourly_retain_count" {

  description = "Number of hourly snapshots to retain - older ones are auto deleted"

  type = number

  # Keep last 24 hourly snapshots = 24 hours of history
  default = 24
}

# -------------------------------------------------------
# VARIABLE: daily_retain_count
# How many daily snapshots to keep
# -------------------------------------------------------
variable "daily_retain_count" {

  description = "Number of daily snapshots to retain - 7 means one week of daily backups"

  type = number

  # Keep 7 days of daily snapshots = 1 week of history
  default = 7
}

# -------------------------------------------------------
# VARIABLE: weekly_retain_count
# How many weekly snapshots to keep
# -------------------------------------------------------
variable "weekly_retain_count" {

  description = "Number of weekly snapshots to retain - 4 means one month of weekly backups"

  type = number

  # Keep 4 weekly snapshots = 1 month of history
  default = 4
}
