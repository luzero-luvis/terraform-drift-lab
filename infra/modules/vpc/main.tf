# -------------------------------------------------------
# FILE: infra/modules/vpc/main.tf
# PURPOSE: Create the VPC and Subnet in AWS
#
# What is a VPC?
#   VPC = Virtual Private Cloud
#   It is your own PRIVATE NETWORK inside AWS.
#   Like a building - all your rooms (EC2, databases, etc) live inside it.
#   Nothing can talk to your resources unless you allow it.
#
# What is a Subnet?
#   Subnet = a smaller section of your VPC network.
#   Like a room inside the building.
#   EC2 instances live inside subnets.
# -------------------------------------------------------

# -------------------------------------------------------
# CREATE THE VPC
# -------------------------------------------------------

# "resource" = create something in AWS
# "aws_vpc" = the thing to create (a VPC)
# "main" = our local name for this VPC inside Terraform code
resource "aws_vpc" "main" {

  # "cidr_block" = the IP address range for this VPC
  # "var.vpc_cidr" = use the value passed from infra/main.tf
  # Example value: "10.0.0.0/16" = 65,536 IP addresses
  cidr_block = var.vpc_cidr

  # "enable_dns_hostnames" = allow EC2 instances to have DNS names
  # true = yes, give them names like "ec2-10-0-1-100.compute.amazonaws.com"
  # Without this, EC2 only has an IP address, no DNS name
  enable_dns_hostnames = true

  # "enable_dns_support" = allow DNS resolution inside the VPC
  # true = yes, resources inside VPC can resolve DNS names
  # Required if you want DNS hostnames to work
  enable_dns_support = true

  # "tags" = labels for this VPC
  tags = {
    # "Name" = shown in the AWS console as the VPC name
    # "${var.project_name}-vpc" = combine project name + "-vpc"
    # Example: "drift-lab-vpc"
    Name = "${var.project_name}-vpc"

    # "Environment" = which environment this belongs to
    Environment = var.environment
  }
}

# -------------------------------------------------------
# CREATE AN INTERNET GATEWAY
# What is an Internet Gateway?
#   Like the FRONT DOOR of your VPC.
#   Without it, nothing inside VPC can reach the internet.
#   And internet cannot reach inside the VPC.
# -------------------------------------------------------

# "aws_internet_gateway" = create an internet gateway
# "main" = our local name for it
resource "aws_internet_gateway" "main" {

  # "vpc_id" = attach this gateway to OUR VPC
  # "aws_vpc.main.id" = get the ID of the VPC we just created above
  # Terraform automatically creates VPC FIRST, then this
  vpc_id = aws_vpc.main.id

  # "tags" = labels
  tags = {
    # Name the gateway same as project
    Name        = "${var.project_name}-igw"
    Environment = var.environment
  }
}

# -------------------------------------------------------
# CREATE A SUBNET
# A subnet is a slice of the VPC with its own IP range
# EC2 instances will live in this subnet
# -------------------------------------------------------

# "aws_subnet" = create a subnet
# "main" = our local name for this subnet
resource "aws_subnet" "main" {

  # "vpc_id" = this subnet belongs to our VPC
  # Get VPC ID from the aws_vpc resource we created above
  vpc_id = aws_vpc.main.id

  # "cidr_block" = IP range for this subnet
  # Must be a SMALLER range that fits inside the VPC CIDR
  # VPC is 10.0.0.0/16, subnet can be 10.0.1.0/24
  cidr_block = var.subnet_cidr

  # "availability_zone" = which physical data center to put subnet in
  # "${var.aws_region}a" would work but we use data source below instead
  # For simplicity, let AWS pick automatically
  # We use data source to get available AZ

  # "map_public_ip_on_launch" = automatically give EC2 a public IP when launched here
  # true = yes, give public IP to any EC2 launched in this subnet
  # This makes EC2 reachable from internet (combined with internet gateway)
  map_public_ip_on_launch = true

  # "tags" = labels
  tags = {
    Name        = "${var.project_name}-subnet"
    Environment = var.environment
    # "Type" = custom tag to describe this subnet type
    Type        = "public"
  }
}

# -------------------------------------------------------
# CREATE A ROUTE TABLE
# What is a Route Table?
#   Like a GPS for your VPC.
#   It tells traffic WHERE to go.
#   "If destination is internet, use the internet gateway."
# -------------------------------------------------------

# "aws_route_table" = create routing rules for the VPC
# "main" = our local name
resource "aws_route_table" "main" {

  # "vpc_id" = this route table belongs to our VPC
  vpc_id = aws_vpc.main.id

  # "route" block = add a routing rule
  route {
    # "cidr_block" = which destination IP range this rule applies to
    # "0.0.0.0/0" = EVERYTHING (all internet traffic)
    cidr_block = "0.0.0.0/0"

    # "gateway_id" = send all internet traffic through internet gateway
    # "aws_internet_gateway.main.id" = our internet gateway ID
    gateway_id = aws_internet_gateway.main.id
  }

  # "tags" = labels
  tags = {
    Name        = "${var.project_name}-rtb"
    Environment = var.environment
  }
}

# -------------------------------------------------------
# ASSOCIATE SUBNET WITH ROUTE TABLE
# The route table rules only apply to subnets that are linked to it.
# We must connect our subnet to the route table we just made.
# -------------------------------------------------------

# "aws_route_table_association" = link a subnet to a route table
# "main" = our local name
resource "aws_route_table_association" "main" {

  # "subnet_id" = which subnet to link
  # Get ID from the subnet we created above
  subnet_id = aws_subnet.main.id

  # "route_table_id" = which route table to link to
  # Get ID from the route table we created above
  route_table_id = aws_route_table.main.id

  # No tags needed on associations
}
