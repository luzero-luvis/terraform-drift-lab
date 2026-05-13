# -------------------------------------------------------
# FILE: infra/modules/ec2/outputs.tf
# PURPOSE: Return values FROM this module TO infra/main.tf
#
# After EC2 is created, we return useful info:
#   - instance ID (to find it in console)
#   - public IP (to SSH into it or visit in browser)
#   - private IP (to connect from inside VPC)
# -------------------------------------------------------

# -------------------------------------------------------
# OUTPUT: instance_id
# The unique ID AWS gave to our EC2 instance
# -------------------------------------------------------
output "instance_id" {

  description = "The EC2 instance ID - use this to find the instance in AWS console"

  # "aws_instance.web.id" means:
  #   - look at resource "aws_instance" named "web"
  #   - get its "id" attribute (AWS auto-generates like "i-0abc123def456")
  value = aws_instance.web.id
}

# -------------------------------------------------------
# OUTPUT: public_ip
# The public IP address of the EC2 instance
# -------------------------------------------------------
output "public_ip" {

  description = "Public IP address of the EC2 instance - use this to SSH or access web server"

  # "aws_instance.web.public_ip" = get the public IP from created EC2
  # Example value: "13.234.56.78"
  # NOTE: If EC2 is stopped and started again, public IP changes
  #       Use Elastic IP if you need a permanent public IP
  value = aws_instance.web.public_ip
}

# -------------------------------------------------------
# OUTPUT: private_ip
# The private IP address (only reachable inside VPC)
# -------------------------------------------------------
output "private_ip" {

  description = "Private IP address inside the VPC - use this for internal communication"

  # "aws_instance.web.private_ip" = get the private IP
  # Example value: "10.0.1.45"
  # Private IPs are stable - they don't change when EC2 stops/starts
  value = aws_instance.web.private_ip
}

# -------------------------------------------------------
# OUTPUT: security_group_id
# The security group ID attached to this EC2
# -------------------------------------------------------
output "security_group_id" {

  description = "The security group ID attached to EC2 - useful for adding more rules later"

  # Get the security group ID
  value = aws_security_group.web.id
}

# -------------------------------------------------------
# OUTPUT: availability_zone
# Which AZ the EC2 instance is running in
# EBS module NEEDS this — volume must be in the same AZ as EC2
# -------------------------------------------------------
output "availability_zone" {

  description = "The availability zone where EC2 is running - EBS volume must be in the same AZ"

  # "aws_instance.web.availability_zone" = the AZ AWS chose for this EC2
  # Example value: "ap-south-1a"
  # AWS picks the AZ automatically based on the subnet
  value = aws_instance.web.availability_zone
}

# -------------------------------------------------------
# OUTPUT: ssh_command
# Ready-to-use SSH command — just copy paste from terminal
# -------------------------------------------------------
output "ssh_command" {

  description = "Copy-paste this command to SSH into the EC2 instance"

  # Build the full SSH command string using the public IP
  # "-i ~/.ssh/luzero" = use the luzero private key
  # "var.ssh_user" = username depends on the AMI (ubuntu for Ubuntu, ec2-user for Amazon Linux)
  value = "ssh -i ~/.ssh/luzero ${var.ssh_user}@${aws_instance.web.public_ip}"
}
