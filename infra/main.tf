# -------------------------------------------------------
# FILE: infra/main.tf
# PURPOSE: The ROOT module - calls VPC and EC2 modules
#
# Think of this file like a "boss" file.
# It does NOT create resources directly.
# Instead it CALLS the modules (smaller files) to do the work.
#
# Flow:
#   main.tf
#     → calls modules/vpc  → creates VPC + Subnet
#     → calls modules/ec2  → creates EC2 inside that subnet
#     → calls modules/ebs  → creates EBS volume + DLM snapshot policy
# -------------------------------------------------------

# -------------------------------------------------------
# CALL THE VPC MODULE
# This tells Terraform: "go to modules/vpc/ folder and run it"
# -------------------------------------------------------

# "module" = call a module (a folder with Terraform code)
# "vpc" = we are naming this module call "vpc" (our internal label)
module "vpc" {

  # "source" = where is the module code located
  # "./modules/vpc" = look in the modules/vpc folder inside current directory
  source = "./modules/vpc"

  # -------------------------------------------------------
  # PASSING INPUT VALUES TO THE VPC MODULE
  # These are like arguments you pass to a function
  # The module's variables.tf defines what inputs it expects
  # -------------------------------------------------------

  # "vpc_cidr" = pass the IP range to the VPC module
  # "var.vpc_cidr" = use the value from infra/variables.tf
  vpc_cidr = var.vpc_cidr

  # "subnet_cidr" = pass the subnet IP range to VPC module
  subnet_cidr = var.subnet_cidr

  # "project_name" = pass project name so module can label resources
  project_name = var.project_name

  # "environment" = pass environment name (dev/prod etc)
  environment = var.environment
}

# -------------------------------------------------------
# CALL THE EC2 MODULE
# This tells Terraform: "go to modules/ec2/ folder and run it"
# IMPORTANT: EC2 module runs AFTER vpc module
# because EC2 needs subnet_id from VPC output
# -------------------------------------------------------

# "module" = calling another module
# "ec2" = our internal label for this module call
module "ec2" {

  # "source" = location of the EC2 module code
  source = "./modules/ec2"

  # -------------------------------------------------------
  # PASSING INPUT VALUES TO THE EC2 MODULE
  # -------------------------------------------------------

  # "subnet_id" = EC2 needs to know WHICH subnet to launch in
  # "module.vpc.subnet_id" means:
  #   - get output from the "vpc" module we called above
  #   - specifically get the "subnet_id" output value
  # This creates an automatic dependency: VPC must exist before EC2
  subnet_id = module.vpc.subnet_id

  # "instance_type" = pass instance size from our variables
  instance_type = var.instance_type

  # "ami_id" = pass which OS image to use
  ami_id = var.ami_id

  # "project_name" = for resource naming
  project_name = var.project_name

  # "environment" = for tagging
  environment = var.environment

  # "vpc_id" = EC2 module needs VPC ID to create security group
  # "module.vpc.vpc_id" = get vpc_id output from vpc module
  vpc_id = module.vpc.vpc_id
}

# -------------------------------------------------------
# CALL THE EBS MODULE
# Runs AFTER ec2 module because EBS needs:
#   1. instance_id   → to attach the volume to EC2
#   2. availability_zone → EBS must be in same AZ as EC2
# -------------------------------------------------------

# "module" = calling the ebs module
# "ebs" = our internal label for this module call
module "ebs" {

  # "source" = location of the EBS module code
  source = "./modules/ebs"

  # -------------------------------------------------------
  # PASSING INPUT VALUES TO THE EBS MODULE
  # -------------------------------------------------------

  # "instance_id" = which EC2 to attach the EBS volume to
  # "module.ec2.instance_id" = get instance ID from ec2 module output
  # Terraform will create EC2 FIRST before creating the EBS volume
  instance_id = module.ec2.instance_id

  # "availability_zone" = EBS MUST be in the same AZ as EC2
  # "module.ec2.availability_zone" = get AZ from ec2 module output
  # AWS auto-picked the AZ when it created EC2 in the subnet
  availability_zone = module.ec2.availability_zone

  # "aws_region" = needed by the pre-destroy snapshot CLI command
  aws_region = var.aws_region

  # "project_name" = for naming and tagging EBS resources
  project_name = var.project_name

  # "environment" = for tagging
  environment = var.environment

  # "snapshot_id" = restore EBS volume from this snapshot
  # null    = create a blank empty volume (default)
  # "snap-0abc..." = restore from snapshot, all data comes back
  snapshot_id = var.snapshot_id

  # These use the defaults from ebs/variables.tf:
  #   volume_size         = 20 GB
  #   hourly_retain_count = 24 snapshots
  #   daily_retain_count  = 7 snapshots
  #   weekly_retain_count = 4 snapshots
  # Override them here if you need different values:
  # volume_size         = 50
  # hourly_retain_count = 48
}
