# iam.tf

# IAM Role for EC2 Instances
resource "aws_iam_role" "ec2_role" {
  name = "${var.project_name}_ec2_role"
  assume_role_policy = jsonencode({
    Version   = "2012-10-17"
    Statement = [{ Action = "sts:AssumeRole", Effect = "Allow", Principal = { Service = "ec2.amazonaws.com" } }]
  })
}

# Policy 1: CloudWatch Agent
resource "aws_iam_role_policy_attachment" "cw_policy" {
  role       = aws_iam_role.ec2_role.name
  policy_arn = "arn:aws:iam::aws:policy/CloudWatchAgentServerPolicy"
}

# Policy 2: SSM (Systems Manager) - REQUIRED FOR NEW PIPELINE
resource "aws_iam_role_policy_attachment" "ssm_policy" {
  role       = aws_iam_role.ec2_role.name
  policy_arn = "arn:aws:iam::aws:policy/AmazonSSMManagedInstanceCore"
}

# Policy 3: S3 Scoped Access (For Avatars) 
# Replaces the dangerous AmazonS3FullAccess with Least Privilege
resource "aws_iam_role_policy" "s3_profile_uploads" {
  name = "${var.project_name}_s3_profile_uploads"
  role = aws_iam_role.ec2_role.id

  policy = jsonencode({
    Version = "2012-10-17"
    Statement = [
      {
        Effect = "Allow"
        Action = [
          "s3:PutObject",
          "s3:PutObjectAcl",
          "s3:GetObject",
          "s3:DeleteObject"
        ]
        Resource = [
          "arn:aws:s3:::protodo-prod-storage",
          "arn:aws:s3:::protodo-prod-storage/*"
        ]
      }
    ]
  })
}

# Policy 4: SSM Parameter Store Access & KMS Decryption (For .env secrets)
resource "aws_iam_role_policy" "ssm_parameter_policy" {
  name = "${var.project_name}_ssm_parameter_policy"
  role = aws_iam_role.ec2_role.id

  policy = jsonencode({
    Version = "2012-10-17"
    Statement = [
      {
        Effect = "Allow"
        Action = [
          "ssm:GetParameter",
          "ssm:GetParameters"
        ]
        Resource = "arn:aws:ssm:*:*:parameter/protodo/prod/env"
      },
      {
        Effect = "Allow"
        Action = [
          "kms:Decrypt"
        ]
        # Allows decryption using the default AWS managed SSM KMS key
        Resource = "*"
      }
    ]
  })
}

# Create an instance profile for the EC2 role
resource "aws_iam_instance_profile" "ec2_profile" {
  name = "${var.project_name}_ec2_profile"
  role = aws_iam_role.ec2_role.name
}






# # IAM Role for EC2 Instances
# resource "aws_iam_role" "ec2_role" {
#   name = "${var.project_name}_ec2_role"
#   assume_role_policy = jsonencode({
#     Version   = "2012-10-17"
#     Statement = [{ Action = "sts:AssumeRole", Effect = "Allow", Principal = { Service = "ec2.amazonaws.com" } }]
#   })
# }

# # Policy 1: CloudWatch Agent
# resource "aws_iam_role_policy_attachment" "cw_policy" {
#   role       = aws_iam_role.ec2_role.name
#   policy_arn = "arn:aws:iam::aws:policy/CloudWatchAgentServerPolicy"
# }

# # Policy 2: SSM (Systems Manager) - REQUIRED FOR NEW PIPELINE
# resource "aws_iam_role_policy_attachment" "ssm_policy" {
#   role       = aws_iam_role.ec2_role.name
#   policy_arn = "arn:aws:iam::aws:policy/AmazonSSMManagedInstanceCore"
# }

# # Policy 3: S3 Full Access (For Avatars)
# resource "aws_iam_role_policy_attachment" "s3_policy" {
#   role       = aws_iam_role.ec2_role.name
#   policy_arn = "arn:aws:iam::aws:policy/AmazonS3FullAccess"
# }

# # Policy 4: SSM Parameter Store Access & KMS Decryption (For .env secrets)
# resource "aws_iam_role_policy" "ssm_parameter_policy" {
#   name = "${var.project_name}_ssm_parameter_policy"
#   role = aws_iam_role.ec2_role.id

#   policy = jsonencode({
#     Version = "2012-10-17"
#     Statement = [
#       {
#         Effect = "Allow"
#         Action = [
#           "ssm:GetParameter",
#           "ssm:GetParameters"
#         ]
#         Resource = "arn:aws:ssm:*:*:parameter/protodo/prod/env"
#       },
#       {
#         Effect = "Allow"
#         Action = [
#           "kms:Decrypt"
#         ]
#         # Allows decryption using the default AWS managed SSM KMS key
#         Resource = "*"
#       }
#     ]
#   })
# }

# # Create an instance profile for the EC2 role
# resource "aws_iam_instance_profile" "ec2_profile" {
#   name = "${var.project_name}_ec2_profile"
#   role = aws_iam_role.ec2_role.name
# }