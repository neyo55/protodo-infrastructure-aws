# terraform.tfvars
# Terraform variables for Protodo AWS infrastructure

# -- AWS Region and Project Settings ---
aws_region   = "eu-central-1"
project_name = "protodo"

# --- APP SERVER CONFIG ---
ec2_instance_type = "t3.micro" # Change to t2.micro or t3.small here easily
ec2_key_name      = "protodo-key"

# --- DATABASE CONFIG ---
db_password          = "your-db-password" # CHANGE THIS to something secure!
db_instance_class    = "db.t3.micro" # Upgrade database size here
db_engine_version    = "13"          # Upgrade Postgres version here
db_allocated_storage = 20            # Increase storage here

# --- STORAGE ---
s3_bucket_name = "protodo-prod-storage"
