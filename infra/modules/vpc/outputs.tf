# -------------------------------------------------------
# FILE: infra/modules/vpc/outputs.tf
# PURPOSE: Return values FROM this module TO whoever called it
#
# After this module creates VPC and Subnet,
# the EC2 module needs the Subnet ID to launch EC2 in it.
# Outputs are how modules SHARE information with each other.
#
# Think of it like a function's return value:
# def create_vpc() -> return { vpc_id, subnet_id }
# -------------------------------------------------------

# -------------------------------------------------------
# OUTPUT: vpc_id
# Return the VPC ID so other modules can use it
# -------------------------------------------------------
output "vpc_id" {

  # "description" = explain what this output is
  description = "The ID of the created VPC - used by EC2 module to attach security groups"

  # "value" = what to return
  # "aws_vpc.main.id" means:
  #   - look at resource "aws_vpc" named "main"
  #   - get its "id" attribute (AWS auto-generates this ID after creation)
  # Example value: "vpc-0abc123def456"
  value = aws_vpc.main.id
}

# -------------------------------------------------------
# OUTPUT: subnet_id
# Return the Subnet ID so EC2 module knows where to launch EC2
# -------------------------------------------------------
output "subnet_id" {

  description = "The ID of the public subnet - EC2 module uses this to launch instance here"

  # "aws_subnet.main.id" = get ID of the subnet we created
  # Example value: "subnet-0abc123def456"
  value = aws_subnet.main.id
}

# -------------------------------------------------------
# OUTPUT: vpc_cidr
# Return the VPC IP range (useful for security group rules)
# -------------------------------------------------------
output "vpc_cidr" {

  description = "The CIDR block of the VPC - useful for security group rules that allow internal traffic"

  # "aws_vpc.main.cidr_block" = return the CIDR block of the VPC
  # Example value: "10.0.0.0/16"
  value = aws_vpc.main.cidr_block
}
