########################################
# CloudWatch Alarms -- Example Configurations
########################################
#
# | Configuration                    | Cost/mo | Use case                   |
# |----------------------------------|---------|----------------------------|
# | 5 standard alarms + SNS email    | ~$1     | Basic service monitoring   |
# | 20 alarms (RDS + ECS + Lambda)   | ~$2.50  | Full-stack observability   |
#

########################################
# ECS Service Alarms
########################################

module "ecs_alarms" {
  source = "../"

  name_prefix           = "myapp-prod"
  alarm_email_addresses = ["ops@example.com"]

  metric_alarms = [
    {
      alarm_name          = "cpu-high"
      description         = "ECS service CPU > 80% for 10 min"
      namespace           = "AWS/ECS"
      metric_name         = "CPUUtilization"
      comparison_operator = "GreaterThanThreshold"
      threshold           = 80
      evaluation_periods  = 2
      period              = 300
      statistic           = "Average"
      dimensions = {
        ClusterName = "myapp-prod-cluster"
        ServiceName = "myapp-api"
      }
    },
    {
      alarm_name          = "memory-high"
      namespace           = "AWS/ECS"
      metric_name         = "MemoryUtilization"
      comparison_operator = "GreaterThanThreshold"
      threshold           = 85
      evaluation_periods  = 2
      period              = 300
      dimensions = {
        ClusterName = "myapp-prod-cluster"
        ServiceName = "myapp-api"
      }
    }
  ]

  tags = { Environment = "production" }
}

########################################
# RDS + Lambda + ALB combined
########################################

module "stack_alarms" {
  source = "../"

  name_prefix           = "myapp-stack"
  alarm_email_addresses = ["ops@example.com", "oncall@example.com"]

  metric_alarms = [
    # RDS
    {
      alarm_name          = "rds-connections-high"
      namespace           = "AWS/RDS"
      metric_name         = "DatabaseConnections"
      comparison_operator = "GreaterThanThreshold"
      threshold           = 80
      evaluation_periods  = 3
      dimensions          = { DBInstanceIdentifier = "myapp-prod-postgres" }
    },
    {
      alarm_name          = "rds-cpu-high"
      namespace           = "AWS/RDS"
      metric_name         = "CPUUtilization"
      comparison_operator = "GreaterThanThreshold"
      threshold           = 90
      evaluation_periods  = 2
      dimensions          = { DBInstanceIdentifier = "myapp-prod-postgres" }
    },
    # ALB
    {
      alarm_name          = "alb-5xx-rate"
      namespace           = "AWS/ApplicationELB"
      metric_name         = "HTTPCode_Target_5XX_Count"
      comparison_operator = "GreaterThanThreshold"
      threshold           = 10
      evaluation_periods  = 1
      period              = 60
      treat_missing_data  = "notBreaching"
      dimensions          = { LoadBalancer = "app/myapp-prod-alb/abc123" }
    },
    # Lambda
    {
      alarm_name          = "lambda-errors"
      namespace           = "AWS/Lambda"
      metric_name         = "Errors"
      comparison_operator = "GreaterThanThreshold"
      threshold           = 5
      evaluation_periods  = 1
      period              = 60
      treat_missing_data  = "notBreaching"
      dimensions          = { FunctionName = "myapp-prod-processor" }
    }
  ]

  # Fire when both CPU and connections are high
  composite_alarms = [
    {
      alarm_name = "rds-critical"
      alarm_rule = "ALARM(\"myapp-stack-rds-cpu-high\") AND ALARM(\"myapp-stack-rds-connections-high\")"
    }
  ]

  tags = { Environment = "production" }
}
