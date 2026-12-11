## Secure Secrets and Database Connectivity


## 1. No real database passwords are hardcoded in `docker-compose.yml`

Every password is read from an environment variable. The `:?` syntax makes Compose stop if a value is missing.

```console
$ grep -n PASSWORD docker-compose.yml
10:      MYSQL_PASSWORD: ${MYSQL_PASSWORD:?Set MYSQL_PASSWORD in .env}
11:      MYSQL_ROOT_PASSWORD: ${MYSQL_ROOT_PASSWORD:?Set MYSQL_ROOT_PASSWORD in .env}
17:      test: ["CMD-SHELL", "MYSQL_PWD=\"$${MYSQL_ROOT_PASSWORD}\" mysqladmin ping -h localhost -u root --silent"]
31:      DB_PASSWORD: ${MYSQL_PASSWORD:?Set MYSQL_PASSWORD in .env}
```

Without a `.env` file, Compose refuses to run, which proves there is no built-in password:

## 2. Local development credentials are supplied through a Git-ignored `.env` file

`.env` is ignored by git, and no `.env` file has ever been committed on any branch.

```console
$ git check-ignore -v .env
.gitignore:43:.env	.env
$ git log --all --diff-filter=A --format=%h -- .env | wc -l
       0
```

## 3. A `.env.example` template is committed without real secrets

```console
$ cat .env.example
MYSQL_PASSWORD=your_local_password
MYSQL_ROOT_PASSWORD=your_local_root_password
```

## 4. Jenkins uses credential bindings rather than plaintext passwords

Secrets are store by ID. No password values appear in the `Jenkinsfile`.

```console
$ grep -nE "credentials\('|withCredentials" Jenkinsfile
80:        NVD_API_KEY            = credentials('nvd-key')  // required: the build stops if this credential is missing
123:                withCredentials([usernamePassword(credentialsId: env.NEXUS_DOCKER_CREDS,
144:                withCredentials([usernamePassword(credentialsId: env.NEXUS_DOCKER_CREDS,
173:                withCredentials([usernamePassword(credentialsId: env.NEXUS_DOCKER_CREDS,
266:                withCredentials([usernamePassword(credentialsId: env.NEXUS_DOCKER_CREDS,
```


## 5. AWS staging and production credentials are managed through an approved secrets mechanism

 AWS Secrets Manager (region `eu-west-3`). Secret names only; v

```console
$ aws secretsmanager list-secrets --profile team11 --region eu-west-3 --query 'SecretList[].Name' --output text
19thoct/terraform/newrelic-api-key
team11/sonarqube/db-password
team11/sonarqube/jenkins-token
team11/rds/bankapp-credentials
team11/staging/rds/bankapp-credentials
```

## 6. Secret-scanning checks are included in the CI pipeline

A dedicated stage runs Trivy's secret scanner on the whole repository. `--exit-code 1` fails the build on any finding.

```console
## found the secret check in the jenkins file and ran the test 
        // 'trivy fs --scanners secret --offline-scan --exit-code 1 .'
        

Step 1: Installed Trivy on my your  
brew install trivy

Step 2: Run the same scan as Jenkins, from the repo root

cd /Users/damianodoh/Bankapp-Application-Repo
trivy fs --scanners secret --offline-scan --exit-code 1 .
...
exit code: 0 means no secrets were found.

```

# 7. The application starts successfully using externally supplied credentials
```console

`README.md` has a dedicated section for the local database setup:
```
