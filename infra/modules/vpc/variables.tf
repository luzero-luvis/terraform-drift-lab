# -------------------------------------------------------
# FILE: infra/modules/vpc/variables.tf
# PURPOSE: Define what inputs the VPC module expects
#
# When infra/main.tf calls this module, it must pass
# values for all variables defined here (unless they have defaults).
#
# Think of this like: function signature in programming
# def create_vpc(vpc_cidr, subnet_cidr, project_name, environment)
# -------------------------------------------------------

# -------------------------------------------------------
# VARIABLE: vpc_cidr
# The IP address range for the entire VPC
# -------------------------------------------------------
variable "vpc_cidr" {

  # "description" = human-readable explanation
  description = "CIDR block for the VPC network - defines the full IP address range"

  # "type" = what kind of value is expected
  # "string" = text value
  type = string

  # No default here = REQUIRED, caller MUST pass this value
  # infra/main.tf passes: vpc_cidr = var.vpc_cidr
}

# -------------------------------------------------------
# VARIABLE: subnet_cidr
# The IP range for the subnet inside the VPC
# -------------------------------------------------------
variable "subnet_cidr" {

  description = "CIDR block for the subnet - must be a subset of vpc_cidr"

  type = string

  # No default = REQUIRED
}

# -------------------------------------------------------
# VARIABLE: project_name
# Used to give meaningful names to resources
# -------------------------------------------------------
variable "project_name" {

  description = "Project name prefix used for naming resources like VPC and subnet"

  type = string

  # No default = REQUIRED
}

# -------------------------------------------------------
# VARIABLE: environment
# Which environment (dev, staging, prod)
# -------------------------------------------------------
variable "environment" {

  description = "Environment name (dev, staging, prod) used for resource tagging"

  type = string

  # "default" = if not passed, use "dev"
  default = "dev"
}
