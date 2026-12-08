variable "subnet_id" {
     default = "subnet-0465d33a36bb9f1ea"
    description = "Subnet ID where the Nexus server will be deployed"
}
variable "keypair" {
    default = "team11-keypair"
    description = "Keypair name for SSH access to the Nexus server"
}
variable "name" {
    default = "team11-digital-banking-nexus-server"
    description = "Name of the Nexus server"
}
variable "vpc_id" {
    default = "vpc-0b1841fc77b1c66ec"
    description = "VPC ID where the Nexus server will be deployed"
}
