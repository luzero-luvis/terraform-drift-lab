# -------------------------------------------------------
# FILE: infra/outputs.tf
# PURPOSE: Show important information after terraform apply
#
# These outputs bubble up values from modules to the top level.
# After "terraform apply" you will see these printed in terminal.
# -------------------------------------------------------

# -------------------------------------------------------
# VPC OUTPUTS
# -------------------------------------------------------

# Print the VPC ID after creation
output "vpc_id" {

  description = "The ID of the VPC that was created"

  # "module.vpc.vpc_id" = get vpc_id output from the vpc module
  # The vpc module defined this output in modules/vpc/outputs.tf
  value = module.vpc.vpc_id
}

# Print the Subnet ID after creation
output "subnet_id" {

  description = "The ID of the public subnet inside the VPC"

  # Get subnet_id from vpc module's outputs
  value = module.vpc.subnet_id
}

# -------------------------------------------------------
# EC2 OUTPUTS
# -------------------------------------------------------

# Print the EC2 instance ID
output "ec2_instance_id" {

  description = "The ID of the EC2 instance - use this to find it in AWS console"

  # "module.ec2.instance_id" = get instance_id output from ec2 module
  value = module.ec2.instance_id
}

# Print the ready-to-use SSH command
output "ssh_command" {

  description = "Copy-paste this command directly to SSH into EC2"

  # Get ssh_command from ec2 module output
  value = module.ec2.ssh_command
}

# Print the EC2 public IP address
output "ec2_public_ip" {

  description = "The public IP address of the EC2 instance"

  # Get the public IP from ec2 module output
  value = module.ec2.public_ip
}

# Print the EC2 private IP address
output "ec2_private_ip" {

  description = "The private IP address of the EC2 instance (inside the VPC)"

  # Get the private IP from ec2 module output
  value = module.ec2.private_ip
}

# -------------------------------------------------------
# EBS OUTPUTS
# -------------------------------------------------------

# Print the EBS volume ID
output "ebs_volume_id" {

  description = "The ID of the EBS data volume attached to EC2"

  # Get volume_id from ebs module output
  value = module.ebs.volume_id
}

# Print the DLM policy ID
output "dlm_policy_id" {

  description = "The ID of the DLM lifecycle policy managing automated snapshots"

  # Get dlm_policy_id from ebs module output
  value = module.ebs.dlm_policy_id
}
