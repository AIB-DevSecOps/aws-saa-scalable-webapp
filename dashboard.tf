resource "aws_cloudwatch_dashboard" "aib" {
  dashboard_name = "aib-saa-overview"
  dashboard_body = jsonencode({
    widgets = concat(
      [
        {
          type   = "metric"
          x      = 0
          y      = 0
          width  = 12
          height = 6
          properties = {
            title  = "ALB requests and target errors"
            region = var.aws_region
            view   = "timeSeries"
            period = 60
            stat   = "Sum"
            metrics = [
              ["AWS/ApplicationELB", "RequestCount", "LoadBalancer", aws_lb.web.arn_suffix],
              ["AWS/ApplicationELB", "HTTPCode_Target_5XX_Count", "LoadBalancer", aws_lb.web.arn_suffix]
            ]
          }
        },
        {
          type   = "metric"
          x      = 12
          y      = 0
          width  = 12
          height = 6
          properties = {
            title  = "ALB healthy targets"
            region = var.aws_region
            view   = "timeSeries"
            period = 60
            stat   = "Average"
            metrics = [
              ["AWS/ApplicationELB", "HealthyHostCount", "LoadBalancer", aws_lb.web.arn_suffix, "TargetGroup", aws_lb_target_group.web.arn_suffix],
              ["AWS/ApplicationELB", "UnHealthyHostCount", "LoadBalancer", aws_lb.web.arn_suffix, "TargetGroup", aws_lb_target_group.web.arn_suffix]
            ]
          }
        },
        {
          type   = "metric"
          x      = 0
          y      = 6
          width  = 12
          height = 6
          properties = {
            title  = "Auto Scaling group CPU"
            region = var.aws_region
            view   = "timeSeries"
            period = 300
            stat   = "Average"
            metrics = [
              ["AWS/EC2", "CPUUtilization", "AutoScalingGroupName", aws_autoscaling_group.web.name]
            ]
          }
        }
      ],
      var.enable_database ? [
        {
          type   = "metric"
          x      = 12
          y      = 6
          width  = 12
          height = 6
          properties = {
            title  = "RDS CPU and database connections"
            region = var.aws_region
            view   = "timeSeries"
            period = 60
            stat   = "Average"
            metrics = [
              ["AWS/RDS", "CPUUtilization", "DBInstanceIdentifier", aws_db_instance.main[0].identifier],
              ["AWS/RDS", "DatabaseConnections", "DBInstanceIdentifier", aws_db_instance.main[0].identifier, { yAxis = "right" }]
            ]
          }
        }
      ] : []
    )
  })
}
