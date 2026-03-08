# asg.tf

# This file defines the Auto Scaling Group and its Launch Template for our application servers. 
# It uses the latest Ubuntu AMI and includes necessary configurations for IAM, security groups, and user data scripts.

# The Launch Template specifies the instance type, key pair, block device mappings, and network interfaces.
data "aws_ami" "ubuntu" {
  most_recent = true
  owners      = ["099720109477"]
  filter {
    name   = "name"
    values = ["ubuntu/images/hvm-ssd/ubuntu-jammy-22.04-amd64-server-*"]
  }
}

# Launch Template for Auto Scaling Group
resource "aws_launch_template" "app_lt" {
  name_prefix = "${var.project_name}-lt-"
  image_id    = data.aws_ami.ubuntu.id

  # === REFACTORED VARIABLES ===
  instance_type = var.ec2_instance_type
  key_name      = var.ec2_key_name
  # ============================

  block_device_mappings {
    device_name = "/dev/sda1"
    ebs {
      volume_size = 20
      volume_type = "gp3"
    }
  }

  iam_instance_profile {
    name = aws_iam_instance_profile.ec2_profile.name
  }

  # IMDSv2 Configuration for Enhanced Security
  metadata_options {
    http_endpoint               = "enabled"
    http_tokens                 = "required" # Enforces IMDSv2 (Secure)
    http_put_response_hop_limit = 3          # Allows Docker to reach the metadata service
  }
  

  network_interfaces {
    associate_public_ip_address = true
    security_groups             = [aws_security_group.app_sg.id]
  }

  user_data = filebase64("${path.module}/script.sh")
}

# Auto Scaling Group
resource "aws_autoscaling_group" "app_asg" {
  vpc_zone_identifier = [aws_subnet.public_1.id, aws_subnet.public_2.id]
  desired_capacity    = 1
  max_size            = 3
  min_size            = 1

  launch_template {
    id      = aws_launch_template.app_lt.id
    version = "$Latest"
  }

  target_group_arns = [aws_lb_target_group.app_tg.arn]

  tag {
    key                 = "Name"
    value               = "ProTodo-Worker"
    propagate_at_launch = true
  }
}


# Auto Scaling Policy for CPU Tracking
resource "aws_autoscaling_policy" "cpu_scaling" {
  name                   = "${var.project_name}-cpu-tracking"
  autoscaling_group_name = aws_autoscaling_group.app_asg.name
  policy_type            = "TargetTrackingScaling"

  target_tracking_configuration {
    predefined_metric_specification {
      predefined_metric_type = "ASGAverageCPUUtilization"
    }
    # If CPU goes above 50%, AWS automatically triggers CloudWatch and adds a server
    target_value = 50.0 
  }
}

