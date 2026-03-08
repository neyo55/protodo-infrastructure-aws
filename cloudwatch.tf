# cloudwatch.tf

# ==========================================
# EC2 Internal Monitoring (CWAgent)
# ==========================================

# 1. High RAM Usage Alert
resource "aws_cloudwatch_metric_alarm" "ec2_high_ram" {
  alarm_name          = "${var.project_name}-ec2-high-ram"
  comparison_operator = "GreaterThanThreshold"
  evaluation_periods  = "2"
  metric_name         = "mem_used_percent"
  namespace           = "CWAgent"
  period              = "60"
  statistic           = "Average"
  threshold           = "70"
  alarm_description   = "WARNING: EC2 Memory usage is above 70%."
  alarm_actions       = [aws_sns_topic.app_alerts.arn]
  ok_actions          = [aws_sns_topic.app_alerts.arn]

  dimensions = {
    AutoScalingGroupName = aws_autoscaling_group.app_asg.name
  }
}

# 2. High Disk Usage Alert
# UPDATED: Removed 'device' and 'fstype' to match the safer script config
resource "aws_cloudwatch_metric_alarm" "ec2_high_disk" {
  alarm_name          = "${var.project_name}-ec2-high-disk"
  comparison_operator = "GreaterThanThreshold"
  evaluation_periods  = "1"
  metric_name         = "disk_used_percent"
  namespace           = "CWAgent"
  period              = "60"
  statistic           = "Average"
  threshold           = "80"
  alarm_description   = "CRITICAL: EC2 Disk space is running out (above 80%)."
  alarm_actions       = [aws_sns_topic.app_alerts.arn]
  ok_actions          = [aws_sns_topic.app_alerts.arn]

  dimensions = {
    AutoScalingGroupName = aws_autoscaling_group.app_asg.name
    path                 = "/"
  }
}

# 3. Standard EC2 CPU Alert
resource "aws_cloudwatch_metric_alarm" "high_cpu" {
  alarm_name          = "${var.project_name}-high-cpu-alarm"
  comparison_operator = "GreaterThanOrEqualToThreshold"
  evaluation_periods  = "1"
  metric_name         = "CPUUtilization"
  namespace           = "AWS/EC2"
  period              = "60"
  statistic           = "Average"
  threshold           = "60"
  alarm_actions       = [aws_sns_topic.app_alerts.arn]
  ok_actions          = [aws_sns_topic.app_alerts.arn]
  alarm_description   = "Warning: CPU is at 60%. ASG is preparing to scale."
  
  dimensions = {
    AutoScalingGroupName = aws_autoscaling_group.app_asg.name
  }
}

# ==========================================
# RDS Monitoring
# ==========================================

resource "aws_cloudwatch_metric_alarm" "rds_low_storage" {
  alarm_name          = "${var.project_name}-rds-low-storage"
  comparison_operator = "LessThanThreshold"
  evaluation_periods  = "1"
  metric_name         = "FreeStorageSpace"
  namespace           = "AWS/RDS"
  period              = "60"
  statistic           = "Average"
  threshold           = "2000000000" # 2GB
  alarm_description   = "CRITICAL: Database has less than 2GB storage remaining."
  alarm_actions       = [aws_sns_topic.app_alerts.arn]
  ok_actions          = [aws_sns_topic.app_alerts.arn]

  dimensions = {
    # FIXED: Changed from .db. to .default. to match my rds.tf
    DBInstanceIdentifier = aws_db_instance.default.identifier
  }
}

resource "aws_cloudwatch_metric_alarm" "rds_high_cpu" {
  alarm_name          = "${var.project_name}-rds-high-cpu"
  comparison_operator = "GreaterThanThreshold"
  evaluation_periods  = "2"
  metric_name         = "CPUUtilization"
  namespace           = "AWS/RDS"
  period              = "60"
  statistic           = "Average"
  threshold           = "70"
  alarm_description   = "WARNING: Database CPU is above 70%."
  alarm_actions       = [aws_sns_topic.app_alerts.arn]
  ok_actions          = [aws_sns_topic.app_alerts.arn]

  dimensions = {
    # FIXED: Changed from .db. to .default. to match my rds.tf
    DBInstanceIdentifier = aws_db_instance.default.identifier
  }
}

resource "aws_cloudwatch_metric_alarm" "rds_low_memory" {
  alarm_name          = "${var.project_name}-rds-low-memory"
  comparison_operator = "LessThanThreshold"
  evaluation_periods  = "1"
  metric_name         = "FreeableMemory"
  namespace           = "AWS/RDS"
  period              = "60"
  statistic           = "Average"
  threshold           = "256000000" # 256MB
  alarm_description   = "WARNING: Database RAM is critically low (under 256MB)."
  alarm_actions       = [aws_sns_topic.app_alerts.arn]
  ok_actions          = [aws_sns_topic.app_alerts.arn]

  dimensions = {
    # FIXED: Changed from .db. to .default. to match my rds.tf
    DBInstanceIdentifier = aws_db_instance.default.identifier
  }
}

# ==========================================
# SNS & Notifications
# ==========================================
# Note: Ensure these don't duplicate what you already have in other TF files!

resource "aws_sns_topic" "app_alerts" {
  name = "${var.project_name}-app-alerts"
}

resource "aws_sns_topic_subscription" "email_alerts" {
  topic_arn = aws_sns_topic.app_alerts.arn
  protocol  = "email"
  endpoint  = "kbneyo55@gmail.com"
}

resource "aws_autoscaling_notification" "scale_notifications" {
  group_names = [aws_autoscaling_group.app_asg.name]

  notifications = [
    "autoscaling:EC2_INSTANCE_LAUNCH",
    "autoscaling:EC2_INSTANCE_TERMINATE",
    "autoscaling:EC2_INSTANCE_LAUNCH_ERROR",
    "autoscaling:EC2_INSTANCE_TERMINATE_ERROR"
  ]

  topic_arn = aws_sns_topic.app_alerts.arn
}






# # ==========================================
# # EC2 Internal Monitoring (CWAgent)
# # ==========================================

# # 1. High RAM Usage Alert (Custom Metric)
# # Triggers if RAM usage inside the OS goes above 70%
# resource "aws_cloudwatch_metric_alarm" "ec2_high_ram" {
#   alarm_name          = "${var.project_name}-ec2-high-ram"
#   comparison_operator = "GreaterThanThreshold"
#   evaluation_periods  = "2"
#   metric_name         = "mem_used_percent"
#   namespace           = "CWAgent"
#   period              = "60"
#   statistic           = "Average"
#   threshold           = "70"
#   alarm_description   = "WARNING: EC2 Memory usage is above 70%."
#   alarm_actions       = [aws_sns_topic.app_alerts.arn]
#   ok_actions          = [aws_sns_topic.app_alerts.arn]

#   dimensions = {
#     AutoScalingGroupName = aws_autoscaling_group.app_asg.name
#   }
# }

# # 2. High Disk Usage Alert (Custom Metric)
# # Triggers if the root volume ('/') usage goes above 80%
# resource "aws_cloudwatch_metric_alarm" "ec2_high_disk" {
#   alarm_name          = "${var.project_name}-ec2-high-disk"
#   comparison_operator = "GreaterThanThreshold"
#   evaluation_periods  = "1"
#   metric_name         = "disk_used_percent"
#   namespace           = "CWAgent"
#   period              = "60"
#   statistic           = "Average"
#   threshold           = "80"
#   alarm_description   = "CRITICAL: EC2 Disk space is running out (above 80%)."
#   alarm_actions       = [aws_sns_topic.app_alerts.arn]
#   ok_actions          = [aws_sns_topic.app_alerts.arn]

#   dimensions = {
#     AutoScalingGroupName = aws_autoscaling_group.app_asg.name
#     path                 = "/"
#     device               = "xvda1"  # This usually matches standard Ubuntu/Amazon Linux root volumes
#     fstype               = "ext4"
#   }
# }

# # CloudWatch Alarm for EC2 High CPU Utilization
# resource "aws_cloudwatch_metric_alarm" "high_cpu" {
#   alarm_name          = "${var.project_name}-high-cpu-alarm"
#   comparison_operator = "GreaterThanOrEqualToThreshold"
#   evaluation_periods  = "1"
#   metric_name         = "CPUUtilization"
#   namespace           = "AWS/EC2"
#   period              = "60"
#   statistic           = "Average"
#   threshold           = "60" # <-- LOWERED to 60%
#   alarm_actions       = [aws_sns_topic.app_alerts.arn]
#   alarm_description   = "Warning: CPU is at 60%. ASG is preparing to scale."
  
#   dimensions = {
#     AutoScalingGroupName = aws_autoscaling_group.app_asg.name
#   }

#   # NOTE: To get emails, you would create an aws_sns_topic and put its ARN here!
#   # alarm_actions = [aws_sns_topic.my_alerts.arn] 
# }

# # ==========================================
# # RDS Monitoring (Database Health)
# # ==========================================

# # 1. Low Storage Space Alert (Critical)
# # Triggers if storage drops below 2GB (2000000000 bytes)
# resource "aws_cloudwatch_metric_alarm" "rds_low_storage" {
#   alarm_name          = "${var.project_name}-rds-low-storage"
#   comparison_operator = "LessThanThreshold"
#   evaluation_periods  = "1"
#   metric_name         = "FreeStorageSpace"
#   namespace           = "AWS/RDS"
#   period              = "60"
#   statistic           = "Average"
#   threshold           = "2000000000" # 2GB in Bytes
#   alarm_description   = "CRITICAL: Database has less than 2GB storage remaining."
#   alarm_actions       = [aws_sns_topic.app_alerts.arn]
#   ok_actions          = [aws_sns_topic.app_alerts.arn]

#   dimensions = {
#     DBInstanceIdentifier = aws_db_instance.db.identifier
#   }
# }

# # 2. High CPU Utilization Alert
# # Triggers if CPU stays above 70% for 2 minutes
# resource "aws_cloudwatch_metric_alarm" "rds_high_cpu" {
#   alarm_name          = "${var.project_name}-rds-high-cpu"
#   comparison_operator = "GreaterThanThreshold"
#   evaluation_periods  = "2"
#   metric_name         = "CPUUtilization"
#   namespace           = "AWS/RDS"
#   period              = "60"
#   statistic           = "Average"
#   threshold           = "70"
#   alarm_description   = "WARNING: Database CPU is above 70%."
#   alarm_actions       = [aws_sns_topic.app_alerts.arn]
#   ok_actions          = [aws_sns_topic.app_alerts.arn]

#   dimensions = {
#     DBInstanceIdentifier = aws_db_instance.db.identifier
#   }
# }

# # 3. Low Freeable Memory Alert
# # Triggers if RAM drops below 256MB (256000000 bytes) - Tuning for t3.micro
# resource "aws_cloudwatch_metric_alarm" "rds_low_memory" {
#   alarm_name          = "${var.project_name}-rds-low-memory"
#   comparison_operator = "LessThanThreshold"
#   evaluation_periods  = "1"
#   metric_name         = "FreeableMemory"
#   namespace           = "AWS/RDS"
#   period              = "60"
#   statistic           = "Average"
#   threshold           = "256000000" # 256MB in Bytes
#   alarm_description   = "WARNING: Database RAM is critically low (under 256MB)."
#   alarm_actions       = [aws_sns_topic.app_alerts.arn]
#   ok_actions          = [aws_sns_topic.app_alerts.arn]

#   dimensions = {
#     DBInstanceIdentifier = aws_db_instance.db.identifier
#   }
# }


# # ------------------------------------------------------
# # SNS configuration for Auto Scaling Notifications
# # ------------------------------------------------------

# # Create the SNS Topic
# resource "aws_sns_topic" "app_alerts" {
#   name = "${var.project_name}-app-alerts"
# }

# # Subscribe your email to the Topic
# resource "aws_sns_topic_subscription" "email_alerts" {
#   topic_arn = aws_sns_topic.app_alerts.arn
#   protocol  = "email"
#   endpoint  = "kbneyo55@gmail.com" # <-- REPLACE THIS
# }

# # ------------------------------------------------------
# # Notify me via email whenever a server scales up or down
# # ------------------------------------------------------
# resource "aws_autoscaling_notification" "scale_notifications" {
#   group_names = [aws_autoscaling_group.app_asg.name]

#   notifications = [
#     "autoscaling:EC2_INSTANCE_LAUNCH",
#     "autoscaling:EC2_INSTANCE_TERMINATE",
#     "autoscaling:EC2_INSTANCE_LAUNCH_ERROR",
#     "autoscaling:EC2_INSTANCE_TERMINATE_ERROR"
#   ]

#   topic_arn = aws_sns_topic.app_alerts.arn
# }