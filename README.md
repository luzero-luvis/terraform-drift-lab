# terraform-drift-lab

Learn Terraform state drift — what it is, how to detect it, how to fix it, and how to protect data with automated EBS snapshots.

---

## What is State Drift?

Terraform keeps a **state file** that remembers everything it created.
If someone deletes a resource manually in AWS console, the state file still thinks it exists.
That mismatch is called **drift**.

```
.tf file says:   EC2 should exist
State file says: EC2 exists
AWS reality:     EC2 is GONE  <- drift!
```

---

## Folder Structure

```
terraform-drift-lab/
├── bootstrap/                  <- Step 1: Create S3 bucket for remote state
│   ├── provider.tf
│   ├── main.tf                 <- S3 bucket + versioning + encryption + block public access
│   └── outputs.tf
│
├── infra/                      <- Step 2: Create all infrastructure
│   ├── backend.hcl             <- S3 backend config + native state locking
│   ├── provider.tf             <- AWS provider + default tags
│   ├── variables.tf            <- All input variables
│   ├── main.tf                 <- Calls vpc, ec2, ebs modules
│   ├── outputs.tf              <- Prints IDs, IPs, SSH command after apply
│   │
│   └── modules/
│       ├── vpc/                <- VPC + Subnet + Internet Gateway + Route Table
│       │   ├── main.tf
│       │   ├── variables.tf
│       │   └── outputs.tf
│       │
│       ├── ec2/                <- EC2 + Security Group + SSH Key Pair
│       │   ├── main.tf
│       │   ├── variables.tf
│       │   └── outputs.tf
│       │
│       └── ebs/                <- EBS Volume + DLM Snapshots + Pre-destroy backup
│           ├── main.tf
│           ├── variables.tf
│           └── outputs.tf
│
├── .gitignore
└── README.md
```

---

## What Gets Created

### bootstrap/
| Resource | Purpose |
|---|---|
| `aws_s3_bucket` | Stores Terraform state file remotely |
| `aws_s3_bucket_versioning` | Keeps old versions of state file |
| `aws_s3_bucket_public_access_block` | Blocks all public access |
| `aws_s3_bucket_server_side_encryption_configuration` | Encrypts state file at rest |

### infra/modules/vpc/
| Resource | Purpose |
|---|---|
| `aws_vpc` | Private network in AWS |
| `aws_subnet` | Public subnet inside VPC |
| `aws_internet_gateway` | Front door — allows internet traffic |
| `aws_route_table` | Routes all traffic through internet gateway |
| `aws_route_table_association` | Links subnet to route table |

### infra/modules/ec2/
| Resource | Purpose |
|---|---|
| `aws_key_pair` | Uploads `~/.ssh/luzero.pub` to AWS for SSH access |
| `aws_security_group` | Firewall — allows SSH (22) and HTTP (80) in, all out |
| `aws_instance` | Ubuntu 24.04 EC2 instance (t3.micro, 20GB gp3 encrypted) |

### infra/modules/ebs/
| Resource | Purpose |
|---|---|
| `aws_iam_role` | IAM role that DLM uses to take snapshots |
| `aws_iam_role_policy` | Permissions for DLM (create/delete snapshots) |
| `aws_ebs_volume` | 20GB gp3 encrypted data disk |
| `aws_volume_attachment` | Attaches EBS disk to EC2 as `/dev/xvdf` |
| `aws_dlm_lifecycle_policy` | Automated snapshot schedules |

---

## How to Run

### Step 1 — Create S3 backend bucket

```bash
cd bootstrap
terraform init
terraform apply
```

Note the `bucket_name` from outputs.

### Step 2 — Update backend.hcl

Edit `infra/backend.hcl` — set `bucket` to your bucket name from Step 1.

### Step 3 — Deploy all infrastructure

```bash
cd infra
terraform init -backend-config=backend.hcl
terraform apply
```

Outputs after apply:

```
dlm_policy_id   = "policy-0abc123..."
ebs_volume_id   = "vol-0abc123..."
ec2_instance_id = "i-0abc123..."
ec2_public_ip   = "13.x.x.x"
ssh_command     = "ssh -i ~/.ssh/luzero ubuntu@13.x.x.x"
subnet_id       = "subnet-0abc123..."
vpc_id          = "vpc-0abc123..."
```

---

## SSH Into EC2

Copy the `ssh_command` from outputs and run it directly:

```bash
ssh -i ~/.ssh/luzero ubuntu@<ec2_public_ip>
```

**Username by AMI:**

| AMI | Username |
|---|---|
| Ubuntu | `ubuntu` |
| Amazon Linux | `ec2-user` |
| CentOS | `centos` |

---

## EBS Volume — Mount and Use

Inside EC2, the EBS volume appears as `nvme1n1` (Nitro instances rename `/dev/xvdf`).

```bash
lsblk                              # see all disks
sudo file -s /dev/nvme1n1          # check if formatted ("data" = raw, safe to format)

# First time only — format the disk
sudo mkfs -t ext4 /dev/nvme1n1

# Every time — mount and use
sudo mkdir /data
sudo mount /dev/nvme1n1 /data
echo "hello" | sudo tee /data/test.txt
```

**Never run `mkfs` again after first time — it wipes all data.**

---

## Automated EBS Snapshots (DLM)

DLM automatically snapshots any EBS volume tagged with `Backup = "true"`.

| Schedule | Frequency | Retention |
|---|---|---|
| Hourly | Every 1 hour | Last 24 snapshots |
| Daily | Every 24 hours at 02:00 UTC | Last 7 snapshots |
| Weekly | Every Sunday at 03:00 UTC | Last 4 snapshots |

No action needed — DLM runs automatically after `terraform apply`.

---

## Pre-Destroy Snapshot

A `local-exec` provisioner runs **before** the EBS volume is deleted.
It creates a final safety snapshot of all data on the disk.

```
terraform destroy
  -> pre-destroy snapshot fires first   <- your data is saved here
  -> then volume is deleted
```

View snapshots:

```bash
aws ec2 describe-snapshots \
  --owner-ids self \
  --region ap-south-1 \
  --query "Snapshots[*].{ID:SnapshotId,State:State,Time:StartTime}" \
  --output table
```

**Always unmount the disk before destroying — otherwise AWS cannot detach it:**

```bash
# Inside EC2 BEFORE running terraform destroy
sudo umount /data
exit

# Then on your machine
terraform destroy
```

---

## Restore from Snapshot

To recreate infrastructure with data restored from a snapshot:

```bash
terraform apply -var="snapshot_id=snap-0abc123..."
```

After apply, mount without formatting:

```bash
ssh -i ~/.ssh/luzero ubuntu@<new_ip>
sudo mkdir /data
sudo mount /dev/nvme1n1 /data    # DO NOT mkfs — data is already here
cat /data/test.txt               # your old data is back
```

---

## Drift Detection Experiment

### Simulate drift — delete EC2 from AWS console

1. Go to AWS Console → EC2 → Terminate instance
2. Do NOT delete the VPC

### Detect drift

```bash
terraform plan
# Shows: aws_instance.web will be CREATED
# Because .tf says EC2 should exist, AWS says it is gone
```

### Sync state with reality

```bash
terraform apply -refresh-only
# Updates state to match AWS
# EC2 removed from state (it no longer exists in AWS)
```

### Recreate EC2

```bash
terraform apply
# State says EC2 missing, .tf says it should exist
# Terraform creates a new EC2
```

---

## Key Commands

| Command | What it does |
|---|---|
| `terraform plan` | Compare .tf + state + AWS, show what changes |
| `terraform apply` | Create/update resources to match .tf files |
| `terraform apply -refresh-only` | Sync state with real AWS, no infra changes |
| `terraform destroy` | Destroy all managed infrastructure |
| `terraform state list` | Show all resources Terraform tracks |
| `terraform state rm <resource>` | Remove resource from state only (not from AWS) |
| `terraform import <resource> <id>` | Import existing AWS resource into state |

---

## Important Gotchas Learned

| Issue | Fix |
|---|---|
| Destroy stuck — volume can't detach | Always `sudo umount /data` before destroying |
| `var.*` not allowed in destroy provisioner | Store values as resource tags, read via `self.tags["key"]` |
| DLM description rejects special chars | Only letters, numbers, spaces, hyphens, underscores allowed |
| DLM interval 168 hours rejected | Use `cron_expression = "cron(0 3 ? * SUN *)"` for weekly |
| SSH permission denied | Check AMI username — Ubuntu uses `ubuntu` not `ec2-user` |
| Volume stuck in `deleting` state | Run `terraform state rm` and let AWS finish on its own |
| Restore from snapshot — no data | Do NOT run `mkfs` — just mount directly |

---

## The 3-Way Comparison Terraform Does

```
.tf files   = What you WANT
State file  = What Terraform REMEMBERS
AWS         = What ACTUALLY EXISTS

Terraform compares all 3 and fixes differences.
```
