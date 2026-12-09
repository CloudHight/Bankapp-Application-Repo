# Scripts bucket: 19thoct-ansible-scripts-275755767148 (Terraform adds the account id)
scripts_bucket_prefix = "19thoct-ansible-scripts"

# Secrets Manager secret holding the PRIVATE key of team11-keypair.
# NOT CREATED YET: create it before running terraform plan.
ssh_key_secret_name = "team11/ansible/ssh-private-key"

# DB secrets: <prefix>/<env>/db-app and <prefix>/<env>/db-migrate (same names as the Jenkinsfile)
db_secret_prefix = "19thoct/bankapp"
