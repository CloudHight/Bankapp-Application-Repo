# ---------- Staging Docker host ----------
# Uses the staging app profile from terraform/app-iam (reads ONLY team11/staging/rds/...).
# Looked up by name.
data "aws_iam_instance_profile" "docker" {
  name = var.docker_instance_profile_name
}
