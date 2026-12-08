variable "keypair" {
    default = "team11-keypair"
    description = "Keypair name for SSH access to the Nexus server"
}
variable "private-key" {
    default = "team11-keypair.pem"
}
variable "name" {
    default = "team11-digital-banking-bastion-server"
    description = "Name of the Bastion server"
}