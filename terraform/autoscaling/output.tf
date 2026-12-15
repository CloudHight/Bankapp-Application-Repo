output "production-asg-id" {
  value = aws_autoscaling_group.production-asg.id
}

output "production-asg-name" {
  value = aws_autoscaling_group.production-asg.name
}

output "production_lt-id" {
  value = aws_launch_template.production_lt.id
}

output "alb_zone_id" {
  value = aws_lb.alb-production.zone_id
}

output "alb_dns_name" {
  value = aws_lb.alb-production.dns_name
}