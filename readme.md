
---

![Terraform](https://img.shields.io/badge/IaC-Terraform-7B42BC?logo=terraform)
![AWS](https://img.shields.io/badge/Cloud-AWS-orange?logo=amazonaws)
![PostgreSQL](https://img.shields.io/badge/Database-PostgreSQL-blue?logo=postgresql)
![AutoScaling](https://img.shields.io/badge/Scaling-AutoScaling-success)
![Monitoring](https://img.shields.io/badge/Monitoring-CloudWatch-yellow)
![License](https://img.shields.io/badge/License-MIT-green)

# ProTodo Production Infrastructure using Terraform as the IaC Tool 

This repository contains the **Infrastructure as Code (IaC)** for deploying the **ProTodo Application** on AWS using **Terraform**.

The infrastructure provisions a **secure, scalable, and production-ready cloud architecture** including:

* Virtual Private Cloud (VPC)
* Application Load Balancer (ALB)
* Auto Scaling EC2 Application Servers
* PostgreSQL RDS Database
* S3 Storage for User Avatars
* IAM Roles and Policies
* CloudWatch Monitoring and Alerts
* AWS SNS Notifications
* Cost Control via AWS Budgets

The architecture follows **best practices for scalability, security, monitoring, and cost management**.

---

# Architecture Overview

```
                     Internet
                        │
                        │
                ┌───────────────┐
                │ Application   │
                │ Load Balancer │
                │   (HTTPS)     │
                └───────┬───────┘
                        │
            ┌───────────┴───────────┐
            │                       │
       Public Subnet A        Public Subnet B
         (10.0.1.0/24)         (10.0.2.0/24)
            │                       │
            │                       │
      ┌──────────────┐      ┌──────────────┐
      │ EC2 Instance │      │ EC2 Instance │
      │ AutoScaling  │      │ AutoScaling  │
      └───────┬──────┘      └───────┬──────┘
              │                     │
              └───────────┬─────────┘
                          │
                    PostgreSQL RDS
                          │
                          │
                      Amazon S3
                 (User Avatar Storage)
```

---

# Infrastructure Components

## 1. Networking (`network.tf`)

The infrastructure runs inside a **custom AWS VPC**.

### Components

* **VPC CIDR:** `10.0.0.0/16`
* **Two public subnets** across different Availability Zones
* **Internet Gateway** for external connectivity
* **Route Tables** allowing outbound internet traffic

### Subnets

| Subnet          | CIDR        | Availability Zone |
| --------------- | ----------- | ----------------- |
| Public Subnet 1 | 10.0.1.0/24 | region-a          |
| Public Subnet 2 | 10.0.2.0/24 | region-b          |

This setup enables:

* **High availability**
* **Load balancer redundancy**

---

# Security Architecture

Security is enforced using **three security groups**.

## ALB Security Group

Allows public web traffic.

Allowed:

* HTTP (80)
* HTTPS (443)
* IPv4 and IPv6

```
0.0.0.0/0
::/0
```

---

## Application Security Group

Allows:

* Traffic from **ALB only** on port `5000`
* SSH access for maintenance
* Outbound internet access

```
ALB → EC2 (Port 5000)
SSH → EC2 (Port 22)
```

---

## Database Security Group

Allows **PostgreSQL traffic only from application servers**

```
EC2 → RDS (Port 5432)
```

The database is **not exposed publicly to the internet**.

---

# Application Load Balancer (`alb.tf`)

The **Application Load Balancer (ALB)** distributes traffic to EC2 instances.

### Features

* Internet-facing
* Multi-AZ deployment
* HTTPS termination
* HTTP → HTTPS redirect
* Health checks

### Listener Configuration

| Port | Protocol | Action                  |
| ---- | -------- | ----------------------- |
| 80   | HTTP     | Redirect to HTTPS       |
| 443  | HTTPS    | Forward to Target Group |

### Health Check

```
Path: /
Port: 5000
Protocol: HTTP
```

---

# Auto Scaling Compute Layer (`asg.tf`)

The application runs on **EC2 instances managed by an Auto Scaling Group**.

### Launch Template

Includes:

* Ubuntu 22.04
* IAM instance profile
* Security groups
* User data bootstrap script
* 20GB gp3 root volume

### IMDSv2 Security

Metadata service requires **IMDSv2** to prevent SSRF attacks.

```
http_tokens = "required"
```

---

## Auto Scaling Policy

Scaling is based on **CPU utilization**.

| Metric          | Threshold |
| --------------- | --------- |
| CPU Utilization | 50%       |

When CPU exceeds **50%**, AWS automatically **launches new instances**.

---

# Database Layer (`rds.tf`)

The infrastructure provisions a **PostgreSQL RDS database**.

### Configuration

| Setting       | Value      |
| ------------- | ---------- |
| Engine        | PostgreSQL |
| DB Name       | todo_db    |
| Username      | todo_user  |
| Instance Type | Variable   |
| Storage       | Variable   |

### Security

* Database accessible **only from EC2 instances**
* Runs inside **VPC subnet group**

---

# Object Storage (`s3.tf`)

An **Amazon S3 bucket** stores user-generated assets such as avatars.

### Bucket Features

* Public read access for uploaded images
* Private bucket ownership
* ACL support enabled
* Public read policy for objects

Example object path:

```
s3://protodo-prod-storage/avatars/user123.png
```

---

# IAM Configuration (`iam.tf`)

EC2 instances assume an IAM role with **least privilege access**.

### Policies Attached

| Policy                       | Purpose                          |
| ---------------------------- | -------------------------------- |
| CloudWatchAgentServerPolicy  | Send metrics to CloudWatch       |
| AmazonSSMManagedInstanceCore | SSM access for remote management |
| Custom S3 Policy             | Upload and manage avatars        |
| SSM Parameter Store Policy   | Retrieve secrets                 |

---

# Secrets Management

Sensitive configuration such as `.env` files are stored in:

```
AWS Systems Manager Parameter Store
```

Access is granted through the EC2 IAM role.

Permissions include:

```
ssm:GetParameter
ssm:GetParameters
kms:Decrypt
```

---

# Monitoring & Alerts (`cloudwatch.tf`)

CloudWatch monitors the system and triggers alerts when thresholds are exceeded.

---

## EC2 Monitoring

Metrics collected via **CloudWatch Agent**.

| Metric | Alert Threshold |
| ------ | --------------- |
| CPU    | 60%             |
| RAM    | 70%             |
| Disk   | 80%             |

---

## RDS Monitoring

| Metric       | Alert  |
| ------------ | ------ |
| CPU          | >70%   |
| Free Storage | <2GB   |
| Free Memory  | <256MB |

---

# Notifications (SNS)

All alerts are delivered via **Amazon SNS**.

Notification types include:

* EC2 scaling events
* Monitoring alarms
* Resource health issues

Alerts are sent to:

```
Email: abc123@gmail.com
```

---

# Cost Protection (AWS Budgets)

A **monthly cost budget** protects against unexpected charges.

| Setting         | Value |
| --------------- | ----- |
| Budget Limit    | $23   |
| Alert Threshold | 100%  |
| Notification    | Email |

When costs exceed **$23/month**, an email alert is sent.

---

---

# Terraform Variables 

Example `variables.tf` reference table.

| Variable               | Description               | Example                |
| ---------------------- | ------------------------- | ---------------------- |
| `project_name`         | Name prefix for resources | `protodo`              |
| `aws_region`           | AWS deployment region     | `eu-central-1`         |
| `ec2_instance_type`    | EC2 instance size         | `t3.micro`             |
| `ec2_key_name`         | SSH key pair              | `protodo-key`          |
| `db_instance_class`    | RDS instance size         | `db.t3.micro`          |
| `db_engine_version`    | PostgreSQL version        | `13`                   |
| `db_password`          | Database password         | `securepassword`       |
| `db_allocated_storage` | RDS storage size          | `20`                   |
| `s3_bucket_name`       | Avatar storage bucket     | `protodo-prod-storage` |

---

# Terraform Outputs

After deployment Terraform outputs useful infrastructure information.

Example outputs:

```
alb_dns_name
rds_endpoint
s3_bucket_name
```

Use the ALB DNS name to access the application.

Example:

```
https://<alb_dns_name>
```


---

# script.sh 

## EC2 Bootstrap Script Explanation

## Overview

This script (`script.sh`) is a **production-ready EC2 bootstrap automation script** designed for the **ProTodo Production Environment**.

It runs on **Ubuntu 22.04 (Jammy)** and prepares the server automatically after launch.

It is:

* Idempotent (safe to re-run)
* Production-hardened
* Fully automated
* Logging enabled
* Secure (uses AWS SSM for secrets)

---

# What This Script Does

The script performs the following steps:

---

## 1️⃣ System Hardening & Safe Execution

```bash
set -euo pipefail
```

This ensures:

* The script stops if any command fails
* Prevents using undefined variables
* Prevents hidden pipeline errors

This is critical for production reliability.

---

## 2️⃣ Logging System

All output is logged to:

```
/var/log/ec2-bootstrap.log
```

It also prints to the console.

This helps with:

* Debugging
* Audit trails
* Production monitoring

---

## 3️⃣ System Update

The script updates the OS:

```bash
apt-get update
apt-get upgrade
```

This ensures the server has the latest security patches.

---

## 4️⃣ Installs Base Dependencies

Installs essential tools:

* `curl`
* `wget`
* `unzip`
* `gnupg`
* `awscli`
* `collectd`

These are required for:

* Package installation
* AWS integrations
* Monitoring

---

## 5️⃣ Installs Python Environment

Installs:

* `python3`
* `pip`
* `venv`
* `build-essential`

This prepares the server for:

* Python applications
* Automation scripts
* Backend services

---

## 6️⃣ Installs and Configures Nginx

```bash
apt-get install nginx
```

Then:

* Enables service
* Restarts service
* Verifies it is running

Nginx can be used for:

* Reverse proxy
* Load balancing
* Serving static files

---

## 7️⃣ Installs Docker (Official Method)

This section:

* Removes old Docker versions
* Cleans leftover containers
* Adds official Docker repository
* Installs:

  * `docker-ce`
  * `docker-compose-plugin`
  * `containerd`

Then:

* Enables Docker service
* Starts Docker
* Verifies installation

This ensures:

✔ Modern Docker version
✔ Secure official packages
✔ Production stability

---

## 8️⃣ PostgreSQL Client Installation

Installs:

```
postgresql-client
```

This allows:

* Connecting to remote PostgreSQL databases
* Running database commands
* Debugging database connections

---

## 9️⃣ AWS CloudWatch Agent Setup

Installs and configures the **Amazon CloudWatch Agent**.

It monitors:

* Memory usage
* Disk usage
* Auto Scaling Group metrics
* Instance ID
* Instance type

Metrics are sent to:

Amazon Web Services CloudWatch

This enables:

* Infrastructure monitoring
* Alerts
* Scaling decisions
* Production observability

---

## 🔟 Firewall Configuration (UFW)

The script installs and configures:

```
UFW (Uncomplicated Firewall)
```

It allows:

* SSH (22)
* Nginx
* App port (5000)
* Monitoring ports
* Node Exporter (9100)
* Database port (3306)

Then it enables the firewall.

This improves server security.

---

## 1️⃣1️⃣ Application Setup

Creates:

```
/home/ubuntu/protodo-app
```

Inside it:

### Generates `docker-compose.yml`

It runs:

* `protodo-web` container
* `node-exporter` container

This ensures:

* Application auto-starts
* Monitoring is enabled
* Containers restart automatically

---

## 1️⃣2️⃣ Secure Secrets Management

Instead of storing secrets inside the script:

It fetches them from:

```
AWS SSM Parameter Store
```

Using:

```bash
aws ssm get-parameter
```

From:

```
/protodo/prod/env
```

This is a **production-grade security approach**.

Secrets are stored in:

Amazon Web Services Systems Manager (SSM)

If retrieval fails, it creates an empty fallback file.

---

## 1️⃣3️⃣ Starts Docker Containers

After setting everything up:

```bash
docker compose up -d
```

This:

* Pulls images
* Starts services
* Runs in detached mode
* Ensures auto-restart

---

## 1️⃣4️⃣ Automated Maintenance (Cron Job)

The script creates a scheduled job:

```
Daily at 3:00 AM
```

Command:

```bash
docker system prune -af
```

This:

* Cleans unused images
* Frees disk space
* Prevents server storage issues

This is production-grade housekeeping.

---

## 1️⃣5️⃣ Final Status Report

At the end, it prints:

* Python version
* Docker version
* Nginx version
* CloudWatch status
* Log file location

This helps confirm successful deployment.

---

# Architecture Impact

This script supports:

* EC2 instance bootstrapping
* Auto Scaling Groups
* Production deployment
* Monitoring integration
* Secure secret injection
* Automated container deployment

It is suitable for:

* DevOps pipelines
* Infrastructure as Code
* Terraform deployments
* Production environments

---

# Security Highlights

✔ No secrets hardcoded
✔ Uses AWS SSM for credentials
✔ Enables firewall
✔ Uses official Docker repository
✔ Logs everything
✔ Idempotent design
✔ Safe to re-run

---

# How It Is Used

Typically this script is passed to:

* EC2 User Data
* Terraform `user_data`
* Auto Scaling Launch Template

So every new instance:

* Installs everything automatically
* Deploys the application
* Starts monitoring
* Configures security

---

# Summary

This script transforms a raw Ubuntu server into a:

* Production-ready
* Docker-enabled
* Monitored
* Secure
* Auto-maintained
* Application-hosting EC2 instance

With zero manual setup required.

---

# Repository Structure

```
protodo-aws-infra/
│
├── provider.tf        # AWS provider configuration
├── network.tf         # VPC, subnets, routes
├── security.tf        # Security groups
├── alb.tf             # Load balancer
├── asg.tf             # Auto Scaling + Launch Template
├── rds.tf             # PostgreSQL database
├── s3.tf              # S3 storage
├── iam.tf             # IAM roles and policies
├── cloudwatch.tf      # Monitoring and alerts
├── billing.tf         # Cost threshold / cost limit
├── outputs.tf         # Terraform outputs
├── variables.tf       # For easy adjustments
├── terraform.tfvars   # For easy adjustments
├── script.sh          # to install the prerequisites 
```

---

# Deployment Instructions

## 1 Install Terraform

```
https://developer.hashicorp.com/terraform/downloads
```

Verify installation:

```
terraform -v
```

---

## 2 Configure AWS Credentials

```
aws configure
```

Provide:

```
AWS Access Key
AWS Secret Key
Region
```

---

## 3 Initialize Terraform

```
terraform init
```

---

## 4 Validate Configuration

```
terraform validate
```

---

## 5 Preview Infrastructure Changes

```
terraform plan
```

---

## 6 Deploy Infrastructure

```
terraform apply
```

Type:

```
yes
```

Terraform will provision all AWS resources.

---

# Destroy Infrastructure

To remove all resources:

```
terraform destroy
```

---

# Security Best Practices Implemented

✔ IAM Least Privilege
✔ IMDSv2 enforced
✔ Secrets stored in Parameter Store
✔ HTTPS enforced
✔ Private database access
✔ Multi-AZ Load Balancer
✔ Monitoring & alerting
✔ Budget alerts

---

# Future Improvements

Potential enhancements:

* NAT Gateway for outbound access
* Terraform remote state with S3 + DynamoDB
* Blue/Green deployments

---

# Author

**Rufai Adeniyi**

DevOps Engineer | Cloud Engineer | Automation

GitHub:
[https://github.com/neyo55](https://github.com/neyo55)

---

### Below are the screenshots from the Infrastructure:

![Billing page](ProTodo-screenshots/AWS%20VPC%20page.JPG)

![Billing page](ProTodo-screenshots/AWS%20ASG%20page.JPG)

![Billing page](ProTodo-screenshots/2%20instance%20healthy-target%20group.JPG)

![Billing page](ProTodo-screenshots/Auto-scalled%20instance.JPG)

![Billing page](ProTodo-screenshots/AWS%20SSM%20Terminal%20page.JPG)

![Billing page](ProTodo-screenshots/Billing%20Alerts%20for%20CloudWatch.JPG)

![Billing page](ProTodo-screenshots/CloudWatch%20high%20usage%20graph.JPG)

![Billing page](ProTodo-screenshots/Error%20502%20Bad%20Gateway%20when%20EC2%20is%20terminated.JPG)

![Billing page](ProTodo-screenshots/Parameter%20store%20for%20env%20file.JPG)

![Billing page](ProTodo-screenshots/ProTodo%20Autoscaling%20email%20alert.JPG)

![High CPU usage](ProTodo-screenshots/ProTodo%20High%20CPU%20usage%20email.JPG)

![S3 Bucket page](ProTodo-screenshots/S3%20Bucket%20page.JPG)

![Target group page](ProTodo-screenshots/Target%20group%20page.JPG)

![Target group health](ProTodo-screenshots/Target%20group%20health.JPG)
