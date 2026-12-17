output "app_instance_profile_name" {
  description = "Attach this to the app servers' launch template"
  value       = aws_iam_instance_profile.app.name
}

output "app_role_arn" {
  value = aws_iam_role.app.arn
}
output "app_staging_instance_profile_name" {
  description = "Attach this to the staging app servers"
  value       = aws_iam_instance_profile.app_staging.name
}

output "app_staging_role_arn" {
  value = aws_iam_role.app_staging.arn
}
