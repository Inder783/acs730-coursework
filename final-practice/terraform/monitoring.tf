
resource "aws_kms_key" "deployment_alerts" {
  description         = "Encryption key for deployment monitoring alerts"
  enable_key_rotation = true

  policy = jsonencode({
    Version = "2012-10-17"
    Statement = [
      {
        Sid    = "EnableAccountPermissions"
        Effect = "Allow"
        Principal = {
          AWS = "arn:aws:iam::${data.aws_caller_identity.current.account_id}:root"
        }
        Action   = "kms:*"
        Resource = "*"
      },
      {
        Sid    = "AllowCloudWatchAlarms"
        Effect = "Allow"
        Principal = {
          Service = "cloudwatch.amazonaws.com"
        }
        Action = [
          "kms:Decrypt",
          "kms:GenerateDataKey*"
        ]
        Resource = "*"
        Condition = {
          StringEquals = {
            "aws:SourceAccount" = data.aws_caller_identity.current.account_id
          }
        }
      }
    ]
  })

  tags = local.common_tags
}

data "aws_caller_identity" "current" {}

resource "aws_sns_topic" "deployment_alerts" {
  name              = "${var.project}-deployment-alerts"
  kms_master_key_id = aws_kms_key.deployment_alerts.arn
  tags              = local.common_tags
}

resource "aws_cloudwatch_metric_alarm" "deployment_unavailable" {
  alarm_name          = "${var.project}-deployment-unavailable"
  alarm_description   = "Fewer than two application replicas available"
  namespace           = "ACS730/FinalPractice"
  metric_name         = "AvailableReplicas"
  statistic           = "Minimum"
  period              = 60
  evaluation_periods  = 2
  datapoints_to_alarm = 2

  comparison_operator = "LessThanThreshold"
  threshold           = 2
  treat_missing_data  = "breaching"

  dimensions = {
    Namespace  = "acs730-final"
    Deployment = "acs730-web"
  }

  alarm_actions = [aws_sns_topic.deployment_alerts.arn]

  tags = local.common_tags
}
