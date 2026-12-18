variable "keypair" {
  default     = "team11-keypair"
  description = "Keypair name for SSH access to the Nexus server"
}
variable "name" {
  default = "team11-app"
}
variable "domain" {
  default = "bankapp-team11.everythingops.io"
}
variable "app_image" {
  description = "Full ECR image URI to deploy"
  type        = string
}