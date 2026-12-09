variable "aws_region" {
  description = "AWS deployment region"
  type        = string
  default     = "eu-west-3"
}

variable "instance_type" {
  description = "Ansible controller EC2 instance type"
  type        = string
  default     = "t3.small"
}


variable "project_name" {
  type    = string
  default = "bankapp"
}

variable "key_name" {
  type    = string
  default = "team11-keypair"
}

variable "ansible_server_name" {
  type    = string
  default = "team11-ansible-server"
}

variable "docker_server_name" {
  type    = string
  default = "team11-docker-server"
}
variable "scripts_bucket_prefix" {

  type    = string

  default = "team11-bankapp-scripts"

}
variable "docker_instance_type" {

  type    = string

  default = "t3.medium"

}