# outputs.tf

output "alb_dns_name" {
  value       = aws_lb.app_alb.dns_name
  description = "The Load Balancer URL (Use this to access the app)"
}

output "rds_endpoint" {
  value       = aws_db_instance.default.address
  description = "The RDS endpoint (Use this to connect to the database)"
}

output "s3_bucket_name" {
  value       = aws_s3_bucket.app_bucket.id
  description = "The S3 bucket name for avatar storage"
}