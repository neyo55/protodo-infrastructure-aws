# variables.tf

variable "aws_region" {
  description = "AWS Region to deploy into"
  default     = "eu-central-1"
}

variable "project_name" {
  description = "Project name prefix for tagging"
  default     = "protodo"
}

variable "ec2_instance_type" {
  description = "EC2 Instance Type for the App (e.g., t3.micro)"
  default     = "t3.micro"
}

variable "ec2_key_name" {
  description = "Name of the SSH Key Pair"
  default     = "protodo-key"
}

variable "db_password" {
  description = "Password for RDS Database"
  sensitive   = true
}

variable "db_instance_class" {
  description = "RDS Instance Size (e.g., db.t3.micro)"
  default     = "db.t3.micro"
}

variable "db_engine_version" {
  description = "PostgreSQL Version"
  default     = "13"
}

variable "db_allocated_storage" {
  description = "RDS Storage Size in GB"
  default     = 20
}

variable "s3_bucket_name" {
  description = "Globally unique name for the S3 bucket"
}