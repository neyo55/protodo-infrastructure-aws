# s3.tf

# Create S3 bucket for storing user avatars and other assets
resource "aws_s3_bucket" "app_bucket" {
  bucket        = var.s3_bucket_name 
  force_destroy = true

  tags = {
    Name        = "ProTodo Production Storage"
    Environment = "Production"
  }
}

# --- 1. ENABLE ACLs (The Fix for "AccessControlListNotSupported") ---
resource "aws_s3_bucket_ownership_controls" "s3_ownership" {
  bucket = aws_s3_bucket.app_bucket.id
  rule {
    object_ownership = "BucketOwnerPreferred"
  }
}

# --- 2. SET BUCKET ACL TO PRIVATE (The Fix for "AccessControlListNotSupported") ---
resource "aws_s3_bucket_acl" "s3_acl" {
  depends_on = [aws_s3_bucket_ownership_controls.s3_ownership]

  bucket = aws_s3_bucket.app_bucket.id
  acl    = "private"  # We start private, but allow public objects via code
}

# Create the 'avatars/' folder placeholder ---
resource "aws_s3_object" "avatars_folder" {
  bucket       = aws_s3_bucket.app_bucket.id
  key          = "avatars/"                # Note the trailing slash
  content_type = "application/x-directory" # Tells S3 this is a folder
}

# PUBLIC ACCESS CONFIGURATION ---
# We must allow ACLs to work, so we turn OFF the "Block ACLs" setting
# Disable "Block Public Access" so users can see their avatars
resource "aws_s3_bucket_public_access_block" "public_access" {
  bucket                  = aws_s3_bucket.app_bucket.id
  block_public_acls       = false # Allow users to upload files with "public-read" ACL
  block_public_policy     = false # Don't ignore those ACLs
  ignore_public_acls      = false
  restrict_public_buckets = false
}

# Bucket Policy to allow public reading of objects
resource "aws_s3_bucket_policy" "public_read" {
  bucket = aws_s3_bucket.app_bucket.id
  policy = jsonencode({
    Version = "2012-10-17"
    Statement = [
      {
        Sid       = "PublicReadGetObject"
        Effect    = "Allow"
        Principal = "*"
        Action    = "s3:GetObject"
        Resource  = "${aws_s3_bucket.app_bucket.arn}/*"
      },
    ]
  })
}
