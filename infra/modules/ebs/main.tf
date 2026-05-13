# -------------------------------------------------------
# FILE: infra/modules/ebs/main.tf
# PURPOSE: Create EBS volume + attach to EC2 + automate snapshots
#
# What is EBS?
#   EBS = Elastic Block Store
#   It is a HARD DRIVE (disk) you attach to an EC2 instance.
#   Like plugging in an external hard drive to your computer.
#   Data on EBS survives even if EC2 is stopped or restarted.
#
# What is AWS DLM?
#   DLM = Data Lifecycle Manager
#   It is an AWS service that AUTOMATICALLY takes snapshots of EBS volumes.
#   You tell it: "take a snapshot every hour, every day, every week"
#   and AWS does it for you — no manual work needed.
#
# What is a Snapshot?
#   A snapshot = a backup/copy of your EBS disk at a point in time.
#   If data gets deleted or corrupted, you can restore from snapshot.
#   Like "System Restore" on Windows or "Time Machine" on Mac.
# -------------------------------------------------------

# -------------------------------------------------------
# SECTION 1: IAM ROLE FOR DLM
# DLM needs permission to take snapshots on your behalf.
# We create an IAM role that DLM can "wear" to get that permission.
#
# Think of it like this:
#   You give a security guard (DLM) a badge (IAM role).
#   The badge says what rooms (AWS actions) the guard is allowed to enter.
# -------------------------------------------------------

# "aws_iam_role" = create an IAM role (a set of permissions an AWS service can use)
# "dlm_lifecycle" = our local name for this role
resource "aws_iam_role" "dlm_lifecycle" {

  # "name" = name of the IAM role shown in AWS console
  name = "${var.project_name}-dlm-role"

  # "assume_role_policy" = which AWS service is ALLOWED to use this role
  # "jsonencode()" = converts Terraform map into JSON string (required by AWS)
  assume_role_policy = jsonencode({

    # "Version" = IAM policy language version (always use "2012-10-17")
    Version = "2012-10-17"

    # "Statement" = list of permission rules
    Statement = [
      {
        # "Action" = what action is being allowed
        # "sts:AssumeRole" = allow this service to take on (assume) this role
        Action = "sts:AssumeRole"

        # "Effect = Allow" = YES this is permitted
        Effect = "Allow"

        # "Principal" = WHO is allowed to assume this role
        Principal = {
          # "Service" = an AWS service (not a human)
          # "dlm.amazonaws.com" = the DLM service specifically
          Service = "dlm.amazonaws.com"
        }
      }
    ]
  })

  # "tags" = labels
  tags = {
    Name        = "${var.project_name}-dlm-role"
    Environment = var.environment
  }
}

# -------------------------------------------------------
# IAM POLICY — what DLM is actually ALLOWED TO DO
# The role above lets DLM assume the role (wear the badge).
# This policy says WHAT specific actions DLM can perform.
# -------------------------------------------------------

# "aws_iam_role_policy" = create and attach a policy to an IAM role
# "dlm_lifecycle" = our local name
resource "aws_iam_role_policy" "dlm_lifecycle" {

  # "name" = name of this policy
  name = "${var.project_name}-dlm-policy"

  # "role" = attach this policy to the IAM role we created above
  # "aws_iam_role.dlm_lifecycle.id" = get ID of the role above
  role = aws_iam_role.dlm_lifecycle.id

  # "policy" = the actual permissions (in JSON format)
  policy = jsonencode({

    Version = "2012-10-17"

    Statement = [
      {
        # "Effect = Allow" = these actions ARE permitted
        Effect = "Allow"

        # "Action" = list of things DLM is allowed to do
        Action = [
          "ec2:CreateSnapshot",    # take a snapshot of a single EBS volume
          "ec2:CreateSnapshots",   # take snapshots of multiple volumes at once
          "ec2:DeleteSnapshot",    # delete old snapshots when retention limit is reached
          "ec2:DescribeInstances", # read EC2 instance info (to find tagged volumes)
          "ec2:DescribeVolumes",   # read EBS volume info
          "ec2:DescribeSnapshots"  # read existing snapshot info
        ]

        # "Resource = *" = these permissions apply to all resources
        Resource = "*"
      },
      {
        Effect = "Allow"

        # "ec2:CreateTags" = allow DLM to tag the snapshots it creates
        # Restricted to snapshots only — principle of least privilege
        Action = ["ec2:CreateTags"]

        # "arn:aws:ec2:*::snapshot/*" = only snapshot resources, not EC2 or VPC
        Resource = "arn:aws:ec2:*::snapshot/*"
      }
    ]
  })
}

# -------------------------------------------------------
# SECTION 2: EBS VOLUME
# The actual data disk to attach to EC2
# -------------------------------------------------------

# "aws_ebs_volume" = create an EBS volume (a disk)
# "data" = our local name for this volume
resource "aws_ebs_volume" "data" {

  # "availability_zone" = which physical data center to create volume in
  # CRITICAL: must be the SAME AZ as the EC2 instance
  # If EC2 is in "ap-south-1a", volume must also be in "ap-south-1a"
  # "var.availability_zone" = passed in from infra/main.tf (from ec2 module output)
  availability_zone = var.availability_zone

  # "snapshot_id" = restore this volume from an existing snapshot
  # "var.snapshot_id" = passed from infra/main.tf
  # If null → blank volume created (default)
  # If "snap-0abc..." → volume created with all snapshot data restored
  snapshot_id = var.snapshot_id

  # "size" = how many GB this disk should be
  # When restoring from snapshot, size must be >= snapshot size
  size = var.volume_size

  # "type" = what kind of disk storage
  # "gp3" = General Purpose SSD v3 (fastest and cheapest SSD option)
  type = "gp3"

  # "encrypted" = encrypt all data on this disk
  # true = yes, encrypt (best practice — data unreadable without AWS key)
  encrypted = true

  # "tags" = labels for this volume
  tags = {
    Name        = "${var.project_name}-ebs-data"
    Environment = var.environment

    # "Backup = true" is the KEY TAG for DLM
    # The DLM policy in Section 3 looks for volumes with this tag
    # DLM will ONLY snapshot volumes that have Backup = "true"
    Backup = "true"

    # -------------------------------------------------------
    # WHY are Region and Project stored as tags?
    #
    # Terraform destroy provisioners CANNOT use var.* at all.
    # Rule: "destroy provisioners can only reference self.*"
    #
    # The workaround: store any values you need during destroy
    # as tags on the resource itself. Then read them back via
    # self.tags["TagName"] inside the provisioner.
    #
    # Think of it like: leaving yourself a sticky note on the
    # resource before destroy runs, then reading that note.
    # -------------------------------------------------------

    # Store region as a tag so the destroy provisioner can read it
    # via self.tags["Region"] instead of var.aws_region
    Region = var.aws_region

    # Store project name as a tag so destroy provisioner can read it
    # via self.tags["Project"] instead of var.project_name
    Project = var.project_name
  }

  # -------------------------------------------------------
  # PRE-DESTROY SNAPSHOT
  #
  # WHY local-exec and not aws_ebs_snapshot resource?
  #   aws_ebs_snapshot resource runs on "terraform apply" — when volume
  #   is brand new and empty. Snapshotting an empty disk is pointless.
  #
  #   local-exec with "when = destroy" runs ONLY during terraform destroy
  #   — when the volume actually has real data worth backing up.
  #
  #   Terraform has no native resource that creates something during destroy.
  #   local-exec is the only option for pre-destroy actions.
  #
  # DLM already handles ongoing automated snapshots (hourly/daily/weekly).
  # This provisioner gives you one final safety snapshot right before
  # the volume is permanently deleted.
  # -------------------------------------------------------
  provisioner "local-exec" {

    # "when = destroy" = ONLY run during destroy, not during apply
    when = destroy

    # "on_failure = continue" = if snapshot fails, still proceed with destroy
    # Change to "fail" if you want destroy to STOP when snapshot fails
    on_failure = continue

    command = <<-EOT

      echo "=========================================="
      echo "  PRE-DESTROY SNAPSHOT STARTING"
      echo "  Volume ID : ${self.id}"
      echo "  Region    : ${self.tags["Region"]}"
      echo "  Time      : $(date '+%Y-%m-%d %H:%M:%S')"
      echo "=========================================="

      aws ec2 create-snapshot \
        --volume-id ${self.id} \
        --description "pre-destroy-${self.id}-$(date +%Y%m%d%H%M%S)" \
        --region ${self.tags["Region"]} \
        --tag-specifications \
          'ResourceType=snapshot,Tags=[
            {Key=Name,Value=pre-destroy-backup-${self.id}},
            {Key=VolumeId,Value=${self.id}},
            {Key=Type,Value=pre-destroy},
            {Key=CreatedBy,Value=terraform-destroy},
            {Key=Project,Value=${self.tags["Project"]}}
          ]' \
        --no-cli-pager \
        --output text

      echo "Snapshot done. Check AWS console: EC2 > Snapshots"
      echo "=========================================="

    EOT
  }
}

# -------------------------------------------------------
# ATTACH THE EBS VOLUME TO THE EC2 INSTANCE
# Creating a volume does NOT automatically attach it.
# We need a separate resource to plug it in.
# -------------------------------------------------------

# "aws_volume_attachment" = attach an EBS volume to an EC2 instance
# "data" = our local name
resource "aws_volume_attachment" "data" {

  # "device_name" = what name the OS inside EC2 will see this disk as
  # "/dev/xvdf" = standard device name for the first extra disk in Linux
  # Inside the EC2 instance you would see it as /dev/xvdf
  device_name = "/dev/xvdf"

  # "volume_id" = which EBS volume to attach
  # Get ID from the volume we created above
  volume_id = aws_ebs_volume.data.id

  # "instance_id" = which EC2 instance to attach the volume to
  # "var.instance_id" = passed from infra/main.tf (from ec2 module output)
  instance_id = var.instance_id
}

# -------------------------------------------------------
# SECTION 3: DLM LIFECYCLE POLICY
# This is the brain of the automated backup system.
# It tells AWS: when to take snapshots and how long to keep them.
#
# Schedules running on this volume:
#   Hourly  → every 1 hour    → keeps last 24  = 24 hours of history
#   Daily   → every 24 hours  → keeps last 7   = 1 week of history
#   Weekly  → every 168 hours → keeps last 4   = 1 month of history
# -------------------------------------------------------

# "aws_dlm_lifecycle_policy" = create a DLM snapshot automation policy
# "ebs_backup" = our local name
resource "aws_dlm_lifecycle_policy" "ebs_backup" {

  # "description" = human-readable label shown in AWS console
  # AWS DLM only allows: letters, numbers, spaces, hyphens, underscores
  # NOT allowed: parentheses () commas , or any other special characters
  description = "${var.project_name} - automated EBS snapshots hourly daily weekly"

  # "execution_role_arn" = which IAM role DLM uses to take snapshots
  # Get the ARN (unique AWS address) of the role we created in Section 1
  # Terraform creates the IAM role FIRST because of this reference
  execution_role_arn = aws_iam_role.dlm_lifecycle.arn

  # "state" = is this policy active?
  # "ENABLED" = yes, DLM will start running snapshots on schedule
  # "DISABLED" = pause all snapshots without deleting the policy
  state = "ENABLED"

  # "policy_details" = the actual snapshot rules
  policy_details {

    # "resource_types" = what to snapshot
    # ["VOLUME"] = snapshot EBS volumes (not EC2 instances)
    resource_types = ["VOLUME"]

    # -------------------------------------------------------
    # SCHEDULE 1: HOURLY SNAPSHOTS
    # Every 1 hour, keep last 24 = rolling 24-hour history
    # -------------------------------------------------------
    schedule {

      # "name" = label shown in AWS console for this schedule
      name = "hourly-snapshots"

      # "create_rule" = when and how often to take snapshots
      create_rule {

        # "interval = 1" + "interval_unit = HOURS" = every 1 hour
        interval      = 1
        interval_unit = "HOURS"

        # "times" = the starting time (UTC, 24-hour format)
        # DLM starts at 00:00 and repeats every 1 hour after
        times = ["00:00"]
      }

      # "retain_rule" = how many snapshots to keep at any time
      retain_rule {

        # "count = 24" = keep 24 snapshots max
        # When 25th is taken, oldest is automatically deleted
        # 24 hourly snapshots = last 24 hours of point-in-time backups
        count = var.hourly_retain_count
      }

      # "tags_to_add" = automatically tag every snapshot this schedule creates
      tags_to_add = {
        SnapshotType = "hourly"       # easy to filter in AWS console
        CreatedBy    = "dlm-auto-backup"
      }

      # "copy_tags = true" = also copy tags from the EBS volume to the snapshot
      # So snapshot inherits: Name, Environment, Project tags from the volume
      copy_tags = true
    }

    # -------------------------------------------------------
    # SCHEDULE 2: DAILY SNAPSHOTS
    # Every 24 hours, keep last 7 = rolling 1-week history
    # -------------------------------------------------------
    schedule {

      name = "daily-snapshots"

      create_rule {

        # "interval = 24" = every 24 hours = once per day
        interval      = 24
        interval_unit = "HOURS"

        # Take daily snapshot at 2 AM UTC
        # Pick a low-traffic time for your application
        times = ["02:00"]
      }

      retain_rule {

        # "count = 7" = keep 7 snapshots = 7 days = 1 week of daily history
        count = var.daily_retain_count
      }

      tags_to_add = {
        SnapshotType = "daily"
        CreatedBy    = "dlm-auto-backup"
      }

      copy_tags = true
    }

    # -------------------------------------------------------
    # SCHEDULE 3: WEEKLY SNAPSHOTS
    # Every Sunday at 3 AM UTC, keep last 4 = rolling 1-month history
    #
    # WHY cron_expression instead of interval?
    #   DLM interval only accepts: 1, 2, 3, 4, 6, 8, 12, 24 (hours)
    #   168 hours (7 days) is NOT in that list — AWS rejects it.
    #   For anything longer than 24 hours, use cron_expression instead.
    # -------------------------------------------------------
    schedule {

      name = "weekly-snapshots"

      create_rule {

        # "cron_expression" = run on a cron schedule instead of a fixed interval
        # "cron(0 3 ? * SUN *)" means:
        #   0       = minute 0
        #   3       = hour 3 (3 AM UTC)
        #   ?       = any day of month (ignored when day-of-week is set)
        #   *       = every month
        #   SUN     = only on Sundays
        #   *       = every year
        # Result: every Sunday at 3:00 AM UTC
        cron_expression = "cron(0 3 ? * SUN *)"
      }

      retain_rule {

        # "count = 4" = keep 4 snapshots = 4 weeks = 1 month of weekly history
        count = var.weekly_retain_count
      }

      tags_to_add = {
        SnapshotType = "weekly"
        CreatedBy    = "dlm-auto-backup"
      }

      copy_tags = true
    }

    # -------------------------------------------------------
    # TARGET TAGS — which volumes DLM will backup
    # DLM scans ALL EBS volumes in your AWS account.
    # It ONLY snapshots volumes that match these tags.
    # Our EBS volume above has Backup = "true" so it matches.
    # -------------------------------------------------------
    target_tags = {
      # Only volumes tagged with Backup = "true" will be snapshotted
      Backup = "true"
    }
  }

  # "tags" = labels for the DLM policy itself
  tags = {
    Name        = "${var.project_name}-dlm-policy"
    Environment = var.environment
  }
}
