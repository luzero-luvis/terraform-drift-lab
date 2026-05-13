# -------------------------------------------------------
# FILE: infra/modules/ec2/main.tf
# PURPOSE: Create the EC2 instance and its Security Group
#
# What is an EC2 instance?
#   EC2 = Elastic Compute Cloud
#   It is a VIRTUAL MACHINE (computer) running in AWS.
#   Like renting a server in Amazon's data center.
#
# What is a Security Group?
#   Like a FIREWALL for your EC2.
#   Controls which traffic is ALLOWED IN and ALLOWED OUT.
#   Without security group, EC2 is completely isolated.
# -------------------------------------------------------

# -------------------------------------------------------
# CREATE SSH KEY PAIR
# Upload your local public key to AWS.
# AWS stores it and injects it into EC2 at launch time.
# You then use your local PRIVATE key to SSH in.
#
# How SSH key pairs work:
#   You have TWO files on your laptop:
#     ~/.ssh/luzero     = PRIVATE key (never share this, never upload)
#     ~/.ssh/luzero.pub = PUBLIC key  (safe to upload anywhere)
#
#   AWS puts the public key inside EC2.
#   When you SSH, your laptop uses private key to prove identity.
#   EC2 checks it against the stored public key — if they match, you're in.
#   Like a lock (public key on EC2) and key (private key on your laptop).
# -------------------------------------------------------

# "aws_key_pair" = upload a public key to AWS
# "deployer" = our local name for this key pair
resource "aws_key_pair" "deployer" {

  # "key_name" = name shown in AWS console under EC2 > Key Pairs
  key_name = "${var.project_name}-key"

  # "public_key" = the content of your .pub file
  # "pathexpand()" = expands "~" to full home directory path
  #   e.g. "~/.ssh/luzero.pub" → "/home/luvistect/.ssh/luzero.pub"
  # "file()" = reads the content of that file
  #   returns the actual public key string inside luzero.pub
  public_key = file(pathexpand(var.public_key_path))

  # "tags" = labels
  tags = {
    Name        = "${var.project_name}-key"
    Environment = var.environment
  }
}

# -------------------------------------------------------
# CREATE SECURITY GROUP
# Must create security group BEFORE EC2,
# because EC2 needs to attach the security group.
# -------------------------------------------------------

# "aws_security_group" = create a firewall/security group
# "web" = our local name for this security group
resource "aws_security_group" "web" {

  # "name" = the security group name shown in AWS console
  name = "${var.project_name}-sg"

  # "description" = explain what this security group does
  description = "Security group for ${var.project_name} EC2 instance - allows SSH access"

  # "vpc_id" = attach this security group to our VPC
  # "var.vpc_id" = value passed from infra/main.tf (came from vpc module output)
  vpc_id = var.vpc_id

  # -------------------------------------------------------
  # INBOUND RULES (ingress = traffic coming IN to EC2)
  # -------------------------------------------------------

  # "ingress" block = allow incoming traffic
  ingress {
    # "description" = explain this rule
    description = "Allow SSH from anywhere - change this to your IP for security"

    # "from_port" = starting port number for this rule
    # Port 22 = SSH (Secure Shell) - used to connect to Linux servers
    from_port = 22

    # "to_port" = ending port (same as from_port for single port)
    to_port = 22

    # "protocol" = which network protocol
    # "tcp" = TCP protocol (used by SSH, HTTP, HTTPS etc)
    protocol = "tcp"

    # "cidr_blocks" = which IP addresses are allowed
    # "0.0.0.0/0" = allow from ANYWHERE (any IP on internet)
    # NOTE: In production, change to your own IP: ["your.ip.address/32"]
    cidr_blocks = ["0.0.0.0/0"]
  }

  # Second inbound rule: allow HTTP traffic (port 80)
  ingress {
    description = "Allow HTTP web traffic from anywhere"

    # Port 80 = HTTP (normal web traffic)
    from_port = 80

    to_port = 80

    protocol = "tcp"

    # Allow from anywhere on internet
    cidr_blocks = ["0.0.0.0/0"]
  }

  # -------------------------------------------------------
  # OUTBOUND RULES (egress = traffic going OUT from EC2)
  # -------------------------------------------------------

  # "egress" block = allow outgoing traffic
  egress {
    description = "Allow all outbound traffic - EC2 can reach internet freely"

    # "from_port = 0" = ALL ports
    from_port = 0

    # "to_port = 0" = ALL ports (0 means all when combined with protocol -1)
    to_port = 0

    # "protocol = -1" = ALL protocols (TCP, UDP, ICMP, everything)
    protocol = "-1"

    # "0.0.0.0/0" = EC2 can connect to any IP on internet
    cidr_blocks = ["0.0.0.0/0"]
  }

  # "tags" = labels for this security group
  tags = {
    Name        = "${var.project_name}-sg"
    Environment = var.environment
  }
}

# -------------------------------------------------------
# CREATE THE EC2 INSTANCE
# This is the actual virtual machine
# -------------------------------------------------------

# "aws_instance" = create an EC2 virtual machine
# "web" = our local name for this EC2 instance
resource "aws_instance" "web" {

  # "ami" = which OS image to use
  # AMI = Amazon Machine Image (like a pre-built OS disk)
  # "var.ami_id" = use the AMI ID passed from variables
  ami = var.ami_id

  # "instance_type" = how powerful the machine should be
  # "var.instance_type" = use instance type from variables (t3.micro)
  instance_type = var.instance_type

  # "subnet_id" = which subnet to launch EC2 in
  # "var.subnet_id" = value passed from infra/main.tf (came from vpc module output)
  # This places EC2 INSIDE the subnet, which is INSIDE the VPC
  subnet_id = var.subnet_id

  # "vpc_security_group_ids" = list of security groups to attach
  # We attach the security group we created just above
  # "[aws_security_group.web.id]" = list containing one security group ID
  # Terraform knows to create security group FIRST because of this reference
  vpc_security_group_ids = [aws_security_group.web.id]

  # "key_name" = which SSH key pair to inject into this EC2
  # "aws_key_pair.deployer.key_name" = get key name from the key pair we created above
  # AWS injects the public key into EC2 at launch time (into ~/.ssh/authorized_keys)
  # You SSH in using: ssh -i ~/.ssh/luzero ec2-user@<public-ip>
  key_name = aws_key_pair.deployer.key_name

  # "associate_public_ip_address" = give this EC2 a public IP address
  # true = yes, make it reachable from internet
  # The subnet already has map_public_ip_on_launch=true, but this is explicit
  associate_public_ip_address = true

  # "root_block_device" = configure the main disk (hard drive) of EC2
  root_block_device {
    # "volume_size" = how many GB of storage
    # 20 = 20 GB disk
    volume_size = 20

    # "volume_type" = type of disk storage
    # "gp3" = General Purpose SSD v3 (faster and cheaper than gp2)
    volume_type = "gp3"

    # "delete_on_termination" = delete disk when EC2 is terminated
    # true = yes, clean up disk when EC2 is deleted
    # Set to false if you want to keep data even after EC2 is deleted
    delete_on_termination = true

    # "encrypted" = encrypt the disk
    # true = yes, encrypt the hard drive (security best practice)
    encrypted = true
  }

  # "tags" = labels for this EC2 instance
  tags = {
    # "Name" = shown as the instance name in AWS console
    Name = "${var.project_name}-ec2"

    # "Environment" = which environment
    Environment = var.environment

    # "DriftDemo" = custom tag for our experiment
    # This helps us identify this EC2 in drift detection demos
    DriftDemo = "true"
  }
}
