# -------------------------------------------------------
# FILE: infra/variables.tf
# PURPOSE: Define all input variables for infra/
#
# Variables are like function parameters in programming.
# Instead of hardcoding values everywhere, we define them here.
# You can change values without touching every single file.
# -------------------------------------------------------

# -------------------------------------------------------
# VARIABLE: aws_region
# What AWS region to create resources in
# -------------------------------------------------------
variable "aws_region" {

  # "description" = explain what this variable is for
  description = "The AWS region to deploy all infrastructure in"

  # "type" = what kind of value this expects
  # "string" = a text value like "ap-south-1"
  type = string

  # "default" = use this value if no other value is given
  # You can override this when running: terraform apply -var="aws_region=us-east-1"
  default = "ap-south-1"
}

# -------------------------------------------------------
# VARIABLE: environment
# Which environment this is (dev, staging, prod)
# -------------------------------------------------------
variable "environment" {

  description = "Environment name - used for tagging and naming resources"

  # "string" = text value
  type = string

  # "default" = dev for learning/experiments
  default = "dev"
}

# -------------------------------------------------------
# VARIABLE: vpc_cidr
# The IP address range for the VPC network
# -------------------------------------------------------
variable "vpc_cidr" {

  description = "CIDR block for the VPC - defines the IP address range for the whole network"

  # "string" = IP range written as text
  type = string

  # "10.0.0.0/16" means:
  #   - Network starts at IP address 10.0.0.0
  #   - /16 means we have 65,536 IP addresses available
  default = "10.0.0.0/16"
}

# -------------------------------------------------------
# VARIABLE: subnet_cidr
# The IP range for the subnet inside the VPC
# -------------------------------------------------------
variable "subnet_cidr" {

  description = "CIDR block for the subnet - a smaller slice of the VPC IP range"

  type = string

  # "10.0.1.0/24" means:
  #   - Subnet starts at 10.0.1.0
  #   - /24 means 256 IP addresses available (smaller than /16 VPC)
  #   - This subnet MUST be inside the VPC range (10.0.0.0/16)
  default = "10.0.1.0/24"
}

# -------------------------------------------------------
# VARIABLE: instance_type
# How powerful the EC2 machine should be
# -------------------------------------------------------
variable "instance_type" {

  description = "EC2 instance type - controls CPU, memory, and cost"

  type = string

  # "t3.micro" = small and cheap instance
  # Free tier eligible - good for learning
  # t3 = burstable performance, micro = smallest size
  default = "t3.micro"
}

# -------------------------------------------------------
# VARIABLE: ami_id
# Which operating system image to use for EC2
# -------------------------------------------------------
variable "ami_id" {

  description = "AMI ID for the EC2 instance - this is the OS image (like Amazon Linux)"

  type = string

  # AMI = Amazon Machine Image (like a disk image / OS template)
  # This ID is for Amazon Linux 2023 in ap-south-1 (Mumbai)
  # IMPORTANT: AMI IDs are different per region - change if using different region
  default = "ami-0f58b397bc5c1f2e8"
}

# -------------------------------------------------------
# VARIABLE: project_name
# Name prefix for all resources (for easy identification)
# -------------------------------------------------------
variable "project_name" {

  description = "Project name used as prefix for all resource names"

  type = string

  # This will be used to name resources like:
  # "drift-lab-vpc", "drift-lab-ec2" etc
  default = "drift-lab"
}

# -------------------------------------------------------
# VARIABLE: snapshot_id
# Restore EBS volume from a snapshot instead of blank disk
# -------------------------------------------------------
variable "snapshot_id" {

  description = "Snapshot ID to restore EBS volume from - null means fresh blank volume"

  type = string

  # null = create blank volume by default
  # Override at apply time to restore from snapshot:
  #   terraform apply -var="snapshot_id=snap-010aac4b46dae47c8"
  default = null
}
