# ==========================================
# Modern AWS Budgets Alarm
# ==========================================


# # ==========================================
# # 1. US-East-1 Provider 
# # (Required to clean up old alarms and manage global billing i used earlier)
# # ==========================================
# provider "aws" {
#   alias  = "us_east_1"
#   region = "us-east-1"
# }

resource "aws_budgets_budget" "monthly_budget" {
  name              = "${var.project_name}-monthly-23-dollar-budget"
  budget_type       = "COST"
  limit_amount      = "23.0"
  limit_unit        = "USD"
  time_unit         = "MONTHLY"
  
  # Budgets require a start date in the past
  time_period_start = "2024-01-01_00:00"

  # Alert me when ACTUAL cost goes above 100% of the $23 limit
  notification {
    comparison_operator        = "GREATER_THAN"
    threshold                  = 100
    threshold_type             = "PERCENTAGE"
    notification_type          = "ACTUAL"
    subscriber_email_addresses = ["kbneyo55@gmail.com"] # <-- It emails you directly!
  }
}







# # 1. Create an Aliased Provider for N. Virginia
# provider "aws" {
#   alias  = "us_east_1"
#   region = "us-east-1"
# }

# # 2. Create a separate SNS Topic for Billing Alerts (in us-east-1)
# resource "aws_sns_topic" "billing_alerts" {
#   provider = aws.us_east_1
#   name     = "${var.project_name}-billing-alerts"
# }

# # 3. Subscribe your email to the Billing Topic
# resource "aws_sns_topic_subscription" "billing_email" {
#   provider  = aws.us_east_1
#   topic_arn = aws_sns_topic.billing_alerts.arn
#   protocol  = "email"
#   endpoint  = "kbneyo55@gmail.com" # <-- REPLACE THIS
# }

# # 4. Create the Billing Alarm ($9 Threshold)
# resource "aws_cloudwatch_metric_alarm" "billing_alarm" {
#   provider            = aws.us_east_1
#   alarm_name          = "${var.project_name}-9-dollar-billing-alarm"
#   comparison_operator = "GreaterThanOrEqualToThreshold"
#   evaluation_periods  = "1"
#   metric_name         = "EstimatedCharges"
#   namespace           = "AWS/Billing"
#   period              = "21600" # Checks every 6 hours
#   statistic           = "Maximum"
  
#   # Change this number to whatever budget you want (e.g., 10 for $10)
#   threshold           = "9.0" 
  
#   alarm_description   = "Triggers when AWS estimated charges exceed $9"
#   alarm_actions       = [aws_sns_topic.billing_alerts.arn]

#   dimensions = {
#     Currency = "USD"
#   }
# }