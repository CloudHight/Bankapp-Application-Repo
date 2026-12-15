resource "aws_sns_topic" "rds_alerts" {
  name = "${var.project_prefix}-bankapp-rds-alerts"

  tags = {
    Name = "${var.project_prefix}-bankapp-rds-alerts"
  }
}

resource "aws_sns_topic_subscription" "rds_alerts_email" {
  count     = var.alarm_email == "" ? 0 : 1
  topic_arn = aws_sns_topic.rds_alerts.arn
  protocol  = "email"
  endpoint  = var.alarm_email
}

resource "aws_cloudwatch_metric_alarm" "rds_high_cpu" {
  alarm_name          = "${aws_db_instance.bankapp.identifier}-high-cpu"
  comparison_operator = "GreaterThanOrEqualToThreshold"
  evaluation_periods  = 2
  metric_name         = "CPUUtilization"
  namespace           = "AWS/RDS"
  period              = 300
  statistic           = "Average"
  threshold           = var.cpu_alarm_threshold
  alarm_description   = "Triggers when BankApp RDS CPU utilization is >= ${var.cpu_alarm_threshold}% for 10 minutes."
  alarm_actions       = [aws_sns_topic.rds_alerts.arn]
  ok_actions          = [aws_sns_topic.rds_alerts.arn]
  treat_missing_data  = "notBreaching"

  dimensions = {
    DBInstanceIdentifier = aws_db_instance.bankapp.identifier
  }

  tags = {
    Name = "${aws_db_instance.bankapp.identifier}-high-cpu"
  }
}

resource "aws_cloudwatch_metric_alarm" "rds_low_free_storage" {
  alarm_name          = "${aws_db_instance.bankapp.identifier}-low-free-storage"
  comparison_operator = "LessThanThreshold"
  evaluation_periods  = 1
  metric_name         = "FreeStorageSpace"
  namespace           = "AWS/RDS"
  period              = 300
  statistic           = "Average"
  threshold           = var.free_storage_alarm_bytes
  alarm_description   = "Triggers when BankApp RDS free storage space falls below threshold."
  alarm_actions       = [aws_sns_topic.rds_alerts.arn]
  ok_actions          = [aws_sns_topic.rds_alerts.arn]
  treat_missing_data  = "notBreaching"

  dimensions = {
    DBInstanceIdentifier = aws_db_instance.bankapp.identifier
  }

  tags = {
    Name = "${aws_db_instance.bankapp.identifier}-low-free-storage"
  }
}

resource "aws_cloudwatch_metric_alarm" "rds_low_freeable_memory" {
  alarm_name          = "${aws_db_instance.bankapp.identifier}-low-freeable-memory"
  comparison_operator = "LessThanThreshold"
  evaluation_periods  = 2
  metric_name         = "FreeableMemory"
  namespace           = "AWS/RDS"
  period              = 300
  statistic           = "Average"
  threshold           = var.freeable_memory_alarm_bytes
  alarm_description   = "Triggers when BankApp RDS freeable memory drops below threshold for 10 minutes."
  alarm_actions       = [aws_sns_topic.rds_alerts.arn]
  ok_actions          = [aws_sns_topic.rds_alerts.arn]
  treat_missing_data  = "notBreaching"

  dimensions = {
    DBInstanceIdentifier = aws_db_instance.bankapp.identifier
  }

  tags = {
    Name = "${aws_db_instance.bankapp.identifier}-low-freeable-memory"
  }
}

resource "aws_cloudwatch_metric_alarm" "rds_high_connections" {
  alarm_name          = "${aws_db_instance.bankapp.identifier}-high-connections"
  comparison_operator = "GreaterThanOrEqualToThreshold"
  evaluation_periods  = 2
  metric_name         = "DatabaseConnections"
  namespace           = "AWS/RDS"
  period              = 300
  statistic           = "Average"
  threshold           = var.connections_alarm_threshold
  alarm_description   = "Triggers when BankApp RDS active connections reach >= ${var.connections_alarm_threshold}."
  alarm_actions       = [aws_sns_topic.rds_alerts.arn]
  ok_actions          = [aws_sns_topic.rds_alerts.arn]
  treat_missing_data  = "notBreaching"

  dimensions = {
    DBInstanceIdentifier = aws_db_instance.bankapp.identifier
  }

  tags = {
    Name = "${aws_db_instance.bankapp.identifier}-high-connections"
  }
}

resource "aws_cloudwatch_metric_alarm" "rds_high_write_latency" {
  alarm_name          = "${aws_db_instance.bankapp.identifier}-high-write-latency"
  comparison_operator = "GreaterThanOrEqualToThreshold"
  evaluation_periods  = 2
  metric_name         = "WriteLatency"
  namespace           = "AWS/RDS"
  period              = 300
  statistic           = "Average"
  threshold           = var.write_latency_alarm_threshold
  alarm_description   = "Triggers when BankApp RDS average write latency is >= 20ms for 10 minutes."
  alarm_actions       = [aws_sns_topic.rds_alerts.arn]
  ok_actions          = [aws_sns_topic.rds_alerts.arn]
  treat_missing_data  = "notBreaching"

  dimensions = {
    DBInstanceIdentifier = aws_db_instance.bankapp.identifier
  }

  tags = {
    Name = "${aws_db_instance.bankapp.identifier}-high-write-latency"
  }
}
