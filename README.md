# Infrastructure as Code: From Zero to Cloud with Terraform

Demo code for the talk at **DevFest in the Cloud 2026** (GDG Belgrade, December 12, 2026).

Terraform builds a small website on AWS: an S3 bucket with two pages, a CloudFront distribution in front of it,
and a visit counter (Lambda + DynamoDB). Everything runs on your laptop in the free
[AWS Emulator](https://docs.aws.amazon.com/emulator/latest/userguide/what-is-service.html).
You don't need an AWS account, and nothing is sent to AWS.

Every step has commands for **macOS / Linux** (bash, zsh) and **Windows** (PowerShell).

---

## 1. Install the tools

| Tool | Why | Get it |
|---|---|---|
| Docker Desktop (Windows: with WSL 2) | runs the emulator | https://docs.docker.com/get-started/get-docker/ |
| Terraform 1.5 or newer | the demo itself | https://developer.hashicorp.com/terraform/install |
| AWS CLI v2 | to check the setup (step 4) and change things "by hand" (steps 7 and 8) | https://docs.aws.amazon.com/cli/latest/userguide/getting-started-install.html |
| git | to clone this repo | https://git-scm.com/downloads |

Then clone the repo:

```bash
git clone https://github.com/zeljkostojkovic/gdg_devfest_demo.git
cd gdg_devfest_demo
```

## 2. Build the emulator image

AWS doesn't publish a ready-made image, so you build one. It downloads about 220 MB and takes 1–3 minutes,
so start it early. The `Dockerfile` picks the right package for your CPU (Apple silicon, Intel or AMD) automatically.

Same command on every system, from the repo root:

```bash
docker build -t aws-emulator emulator/
docker run --rm aws-emulator -v
```

The second command prints the emulator version. The demo was tested with 1.0.1172 and 1.0.1192.
The emulator gets new releases almost daily, and the build always takes the newest one.

## 3. Start the emulator (terminal 1)

Open a terminal, start the emulator, and **leave it running**.

**macOS / Linux:**

```bash
mkdir -p ~/.aws/emulator
PORT=9297
ENDPOINT_PORTS=20
RANGE=$((PORT+1))-$((PORT+ENDPOINT_PORTS))
docker run --rm --memory=2g --memory-swap=2g \
  -p 127.0.0.1:$PORT:$PORT -p 127.0.0.1:$RANGE:$RANGE -e EMULATOR_LISTENER_PORT_RANGE=$RANGE \
  -e HOME="$HOME" -v "$HOME/.aws/emulator:$HOME/.aws/emulator" \
  aws-emulator -p $PORT
```

**Windows (PowerShell):**

```powershell
New-Item -ItemType Directory -Force "$env:USERPROFILE\.aws\emulator"
$port = 9297
$endpointPorts = 20
$range = "$($port+1)-$($port+$endpointPorts)"
docker run --rm --memory=2g --memory-swap=2g `
  -p "127.0.0.1:${port}:${port}" -p "127.0.0.1:${range}:${range}" -e EMULATOR_LISTENER_PORT_RANGE=$range `
  -v "$env:USERPROFILE\.aws\emulator:/home/emulator/.aws/emulator" `
  aws-emulator -p $port
```

What this does:

- The emulator serves the AWS APIs at `https://127.0.0.1:9297`.
- Some resources, such as CloudFront and Lambda function URLs, get their own address on ports 9298–9317.
- On every start it writes fresh credentials and a certificate to `~/.aws/emulator/9297/`
  (Windows: `%USERPROFILE%\.aws\emulator\9297\`).
- Everything is kept in memory. **Ctrl+C stops it and deletes all resources.**

## 4. Point your terminal at the emulator (terminal 2)

Open a **second** terminal in the repo folder. These settings apply only to this terminal window.
The first line removes any real AWS credentials, which the emulator would reject.

**macOS / Linux:**

```bash
unset AWS_ACCESS_KEY_ID AWS_SECRET_ACCESS_KEY AWS_SESSION_TOKEN AWS_PROFILE
export AWS_ENDPOINT_URL=https://127.0.0.1:9297
export AWS_SHARED_CREDENTIALS_FILE=~/.aws/emulator/9297/emulator_credentials
export AWS_CONFIG_FILE=~/.aws/emulator/9297/config
export AWS_CA_BUNDLE=~/.aws/emulator/9297/ca.pem
export AWS_EC2_METADATA_DISABLED=true
export AWS_DISABLE_HOST_PREFIX_INJECTION=true
export AWS_REGION=us-east-1
export AWS_DEFAULT_REGION=us-east-1
```

**Windows (PowerShell):**

```powershell
Remove-Item Env:AWS_ACCESS_KEY_ID, Env:AWS_SECRET_ACCESS_KEY, Env:AWS_SESSION_TOKEN, Env:AWS_PROFILE -ErrorAction SilentlyContinue
$env:AWS_ENDPOINT_URL = "https://127.0.0.1:9297"
$env:AWS_SHARED_CREDENTIALS_FILE = "$env:USERPROFILE\.aws\emulator\9297\emulator_credentials"
$env:AWS_CONFIG_FILE = "$env:USERPROFILE\.aws\emulator\9297\config"
$env:AWS_CA_BUNDLE = "$env:USERPROFILE\.aws\emulator\9297\ca.pem"
$env:AWS_EC2_METADATA_DISABLED = "true"
$env:AWS_DISABLE_HOST_PREFIX_INJECTION = "true"
$env:AWS_REGION = "us-east-1"
$env:AWS_DEFAULT_REGION = "us-east-1"
```

Check that it works:

**macOS / Linux:**

```bash
curl --cacert $AWS_CA_BUNDLE https://127.0.0.1:9297/__admin/health   # prints: ok
aws sts get-caller-identity                                           # Account must be 000000000000
```

**Windows (PowerShell):** use `curl.exe`, not `curl`. In Windows PowerShell, `curl` means something else.

```powershell
curl.exe --cacert $env:AWS_CA_BUNDLE https://127.0.0.1:9297/__admin/health
aws sts get-caller-identity
```

If you see your own AWS account number instead of `000000000000`, your requests are going to real AWS: repeat step 4.

## 5. Deploy with Terraform

All the commands from here on are the same on every system. Run them in terminal 2:

```bash
cd infra
terraform init        # downloads the providers (aws, archive)
terraform plan        # shows what will be created: 14 resources
terraform apply       # type "yes"; takes about a minute (CloudFront is the slow one)
terraform output      # prints the addresses: url, counter_url
```

Open `url` in your browser, then click through to the counter page. Every reload adds 1.
Use the address from `terraform output`: the port (usually 9299) depends on the order resources were created in.

What's in `infra/`:

| File | What it holds |
|---|---|
| `versions.tf` | Terraform and provider versions |
| `provider.tf` | the AWS provider, pointed at the emulator (the commented block shows real AWS) |
| `main.tf` | S3 bucket, `index.html`, website hosting, public read access, CloudFront |
| `counter.tf` | counter page, DynamoDB table, IAM role and policy, Lambda function, function URL |
| `outputs.tf` | the addresses printed after `apply` |
| `site/`, `lambda/` | the web pages and the Lambda code |

## 6. Change something in code

Open `infra/site/index.html` and change the heading text:

```html
<h1>Hello, DevFest Belgrade!</h1>
```

Then:

```bash
terraform plan        # aws_s3_object.index will be updated in-place (~ etag)
terraform apply
```

Reload the page, and the new heading shows. Terraform noticed because the file's MD5 hash (`etag`) changed.

## 7. Change something by hand (drift)

Someone deletes the function's IAM policy outside Terraform:

```bash
aws iam delete-role-policy --role-name devfest-counter --policy-name update-visits
```

Reload the counter page: it fails, because Lambda may no longer write to DynamoDB. Now compare:

```bash
terraform plan -refresh=false   # "No changes." Only compares code with the state file
terraform plan                  # reads the real objects first: the policy "will be created"
terraform apply                 # the counter works again and keeps its number
```

`terraform plan` checks the real objects but **doesn't save** what it finds: `terraform.tfstate` changes only on
`apply`. `terraform plan -refresh-only` shows only what changed outside Terraform.

## 8. Change data by hand

Set the counter back to 0, directly in DynamoDB:

```bash
aws dynamodb put-item --table-name devfest-visits --item file://reset-counter.json
```

Reload the counter page and it shows 1. Then run:

```bash
terraform plan                  # "No changes."
```

Terraform manages the **table**, not the **data** your application writes into it.

## 9. Clean up

```bash
terraform destroy     # type "yes"; about a minute
```

Then stop the emulator with Ctrl+C in terminal 1.

If you restart the emulator without running `destroy` first, its resources are gone but `terraform.tfstate` still
lists them. Delete the state files before the next `apply`:

```bash
rm terraform.tfstate*                 # macOS / Linux
Remove-Item terraform.tfstate*        # Windows (PowerShell)
```

## Troubleshooting

| Problem | Fix |
|---|---|
| `aws sts get-caller-identity` shows your real account | Step 4 wasn't run in this terminal, or `AWS_PROFILE` is still set. |
| Errors about certificates or `x509` | Restart the emulator, then repeat step 4. The certificate changes on every start. |
| `port is already allocated` | Something else uses ports 9297–9317. Stop it, or stop an old emulator with `docker ps` and `docker stop <id>`. |
| The emulator container stops with exit code 137 | It ran out of memory. Give Docker Desktop more memory in its settings. |
| `terraform apply` wants to recreate everything | The emulator was restarted. See step 9. |
| The page doesn't open on 9298 | Use the address from `terraform output`; it's usually 9299. |
| You changed the AWS provider to 6.x and S3 fails with `000000000000.127.0.0.1: no such host` | Provider 6.23.0+ reads bucket tags through S3 Control, which the emulator can't serve yet ([aws/aws-emulator#56](https://github.com/aws/aws-emulator/issues/56)). Keep 5.100.0. |

## Sources

- AWS Emulator user guide: https://docs.aws.amazon.com/emulator/latest/userguide/what-is-service.html
- Running the emulator in Docker: https://docs.aws.amazon.com/emulator/latest/userguide/getting-started-docker.html
- Pointing SDKs and tools at the emulator: https://docs.aws.amazon.com/emulator/latest/userguide/point-sdk-to-emulator.html
- AWS Emulator on GitHub (releases, issues): https://github.com/aws/aws-emulator
- Terraform AWS provider 5.100.0 docs: https://registry.terraform.io/providers/hashicorp/aws/5.100.0/docs
- Terraform CLI commands (`plan`, `apply`, `-refresh=false`, `-refresh-only`): https://developer.hashicorp.com/terraform/cli/commands

Tested on macOS (Apple silicon) with Terraform 1.17.3 and AWS Emulator 1.0.1172 and 1.0.1192.
The Windows commands follow the AWS Emulator guide.
