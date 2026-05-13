# -------------------------------------------------------
# FILE: infra/modules/ec2/variables.tf
# PURPOSE: Define what inputs the EC2 module expects
#
# infra/main.tf calls this module and passes these values.
# This file defines what the module needs to work.
# -------------------------------------------------------

# -------------------------------------------------------
# VARIABLE: subnet_id
# Which subnet to launch EC2 in
# -------------------------------------------------------
variable "subnet_id" {

  description = "Subnet ID where EC2 instance will be launched - comes from VPC module output"

  # "string" = text value (subnet IDs are text like "subnet-0abc123")
  type = string

  # No default = REQUIRED - caller must pass this
  # infra/main.tf passes: subnet_id = module.vpc.subnet_id
}

# -------------------------------------------------------
# VARIABLE: vpc_id
# Which VPC this EC2 belongs to (needed for security group)
# -------------------------------------------------------
variable "vpc_id" {

  description = "VPC ID where the security group will be created - comes from VPC module output"

  type = string

  # No default = REQUIRED
}

# -------------------------------------------------------
# VARIABLE: instance_type
# How big/powerful the EC2 machine should be
# -------------------------------------------------------
variable "instance_type" {

  description = "EC2 instance type that controls CPU and memory - t3.micro is free tier eligible"

  type = string

  # "t3.micro" = small and cheap, good for learning
  # Free tier: 750 hours/month free
  default = "t3.micro"
}

# -------------------------------------------------------
# VARIABLE: ami_id
# Which operating system image to use
# -------------------------------------------------------
variable "ami_id" {

  description = "AMI ID of the OS image to use - must match the region you are deploying in"

  type = string

  # This default is Amazon Linux 2023 in ap-south-1 (Mumbai)
  # If you change region, you must change this AMI ID too
  default = "ami-0f58b397bc5c1f2e8"
}

# -------------------------------------------------------
# VARIABLE: project_name
# For naming and tagging resources
# -------------------------------------------------------
variable "project_name" {

  description = "Project name used as prefix for EC2 instance name and tags"

  type = string

  # No default = REQUIRED
}

# -------------------------------------------------------
# VARIABLE: environment
# For tagging resources (dev, staging, prod)
# -------------------------------------------------------
variable "environment" {

  description = "Environment name for tagging the EC2 instance"

  type = string

  # Default to dev
  default = "dev"
}

# -------------------------------------------------------
# VARIABLE: public_key_path
# Path to your local SSH public key file
# This key gets uploaded to AWS and attached to EC2
# so you can SSH into the instance
# -------------------------------------------------------
variable "public_key_path" {

  description = "Path to the SSH public key file on your local machine - uploaded to AWS as a key pair"

  type = string

  # "pathexpand" is not used here — it is used inside main.tf when reading the file
  # Example value: "~/.ssh/luzero.pub"
  default = "~/.ssh/luzero.pub"
}

# -------------------------------------------------------
# VARIABLE: ssh_user
# The default Linux username depends on which AMI you use
# -------------------------------------------------------
variable "ssh_user" {

  description = "SSH username for the AMI - differs per OS: ubuntu=Ubuntu, ec2-user=AmazonLinux, centos=CentOS"

  type = string

  # Ubuntu AMI (ami-0f58b397bc5c1f2e8) uses "ubuntu"
  # Amazon Linux uses "ec2-user"
  # Change this if you switch to a different AMI
  default = "ubuntu"
}
