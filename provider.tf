# provider.tf

# This file defines the AWS provider and its configuration. 
# It specifies which version of the AWS provider to use and sets the default region for all AWS resources defined in this Terraform project.
terraform {
  required_providers {
    aws = {
      source  = "hashicorp/aws"
      version = "~> 5.0"
    }
  }
}

provider "aws" {
  region = var.aws_region
}