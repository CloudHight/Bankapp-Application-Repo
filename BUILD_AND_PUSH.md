# Build and push the BankApp image (DBA-37)

```bash
export AWS_PROFILE=team11
REPO=$(terraform -chdir=terraform/ecr output -raw repository_url)
TAG=$(git rev-parse --short HEAD)

mvn -B package -DskipTests
docker build --build-arg JAR_FILE=target/bankapp.jar -t "$REPO:$TAG" .

aws ecr get-login-password --region eu-west-3 | docker login --username AWS --password-stdin "${REPO%%/*}"
docker push "$REPO:$TAG"

echo "app_image = \"$REPO:$TAG\""   # put this in terraform/autoscaling/terraform.tfvars (not committed)
```

## Order
1. `terraform/ecr`: init, plan, apply
2. Build and push (above)
3. `terraform/autoscaling`: merge launch_template_changes, plan, share the plan, apply
4. Target group: wait for **healthy**
5. dns-ssl: set `bankapp_alb`, apply → https://app.bankapp-team11.everythingops.io

## Debug on a server (SSM)
`sudo cat /var/log/bankapp-userdata.log` and `sudo docker logs bankapp`
