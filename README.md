# Freedoom on AWS ECS Fargate

This is a hands-on cloud infrastructure project that I built to deploy a containerized Freedoom web application on AWS using Terraform, Docker, Amazon ECR and Amazon ECS Fargate.

The idea behind this project was to practice deploying a Docker application without having to provision or manage EC2 instances. I also wanted to get hands-on experience with AWS networking, load balancing, DNS, IAM roles and container monitoring. I use Docker Desktop with the Freedoom image already available locally, then deploy the infrastructure in two Terraform applies with an ECR image upload in between.

## Architecture

```mermaid
flowchart LR
    U[Web browser] --> DNS[Amazon Route 53]
    DNS --> ALB[Application Load Balancer]
    subgraph VPC["VPC - 10.0.0.0/16"]
        ALB
        A["Public subnet 1 - 10.0.1.0/24"]
        B["Public subnet 2 - 10.0.2.0/24"]
        ALB --- A
        ALB --- B
        ALB -->|HTTP 80 / IP target group| ECS["ECS Fargate task in subnet 1"]
    end
    LOCAL[Local Docker image] --> ECR[Amazon ECR]
    ECR -->|Image pull| ECS
    ECS --> CW[Amazon CloudWatch Logs]
    TF[Terraform] --> VPC
    TF --> STATE[Amazon S3 remote state]
```

The application is accessed through an internet-facing Application Load Balancer (ALB). Route 53 maps a custom DNS name to the ALB using a CNAME record. The load balancer is attached to public subnets in two Availability Zones, while the current ECS service runs tasks in the first subnet. The task pulls its Docker image from ECR and sends its container logs to CloudWatch.

## Technologies and AWS services used

| Technology / service | Purpose |
| --- | --- |
| Terraform (HCL) | Provision and manage the AWS infrastructure |
| Docker Desktop | Manage the existing local container image and push it to ECR |
| Amazon ECR | Store the container image with scan-on-push enabled |
| Amazon ECS Fargate | Run containers without managing EC2 instances |
| Amazon VPC | Provide networking for the ALB and ECS tasks |
| Public subnets, route table and Internet Gateway | Provide internet connectivity |
| Application Load Balancer | Forward HTTP requests to healthy ECS tasks |
| Security groups | Allow public HTTP access to the ALB and restrict task ingress to the ALB |
| AWS IAM | Provide the ECS task execution role for image pulls and logging |
| Amazon Route 53 | Resolve the custom domain name to the ALB |
| Amazon CloudWatch Logs | Capture container logs with seven-day retention |
| Amazon S3 | Store Terraform remote state |
| Bash and PowerShell | Authenticate, tag and push the image to ECR |

## Prerequisites

Before deploying this project, make sure you have the following:

### Local tools

- [Terraform](https://developer.hashicorp.com/terraform/install) with support for the AWS provider version 6.x.
- [AWS CLI v2](https://docs.aws.amazon.com/cli/latest/userguide/getting-started-install.html).
- [Docker Desktop](https://docs.docker.com/desktop/) installed and running in Linux-container mode, with the Docker engine available to the CLI.
- Git, if cloning this repository.
- Bash (Linux, macOS, WSL or Git Bash on Windows) for the shell scripts, or PowerShell for the Windows image-upload script.
- A locally available Linux/AMD64-compatible Freedoom web application image named `freedoom:latest`, serving HTTP on port 80 with a successful response at `/`.

**Image availability:** I already have the `freedoom:latest` image in Docker Desktop, so there is no image build step in my deployment process. This repository contains the Terraform infrastructure and deployment scripts. Anyone reproducing the project must have their own compatible image available locally before pushing to ECR. The Dockerfile, application source and image archive are not included.

### AWS requirements

- An active AWS account with access to the `us-east-1` region.
- Configured AWS CLI credentials and Terraform authentication, preferably short-lived credentials through AWS IAM Identity Center or an assumed role. The deploying identity needs permissions for VPC, EC2 networking, ELB, ECS, ECR, IAM role creation and passing, CloudWatch Logs, Route 53 and the S3 state backend.
- An existing private S3 bucket for Terraform state. Enable bucket versioning, encryption and Block Public Access. The backend bucket must be available before running `terraform init`.
- An existing public Route 53 hosted zone for a domain you control, with DNS delegation configured if you want to use a custom domain. If you do not have a domain or hosted zone, omit the resources and data source in `route53.tf` before the first deployment and use the ALB DNS name instead.
- Sufficient service quotas and a budget for the AWS resources created by this project.

Check your local setup:

```bash
terraform version
aws --version
aws sts get-caller-identity
docker version
docker image inspect freedoom:latest
```

## Project structure

```text
.
├── main.tf                 # AWS provider, S3 backend and ECR repository
├── network.tf              # VPC, subnets, Internet Gateway and routing
├── sg.tf                   # ALB and ECS security groups
├── alb.tf                  # ALB, listener and IP target group
├── ecs.tf                  # ECS cluster, task definition, service and IAM role
├── cloudwatch.tf           # Container log group
├── route53.tf              # DNS hosted zone lookup and CNAME record
├── variables.tf            # Desired task count variable (optional scripted workflow)
├── push-to-ecr.sh          # ECR image upload (Bash)
├── push-to-ecr.ps1         # ECR image upload (PowerShell)
├── depoly.sh               # Optional deployment script (requires variable-based task count)
├── .terraform.lock.hcl     # Provider dependency lock file
└── README.md
```

## Deployment

I deploy this project in three stages.

1. Apply Terraform with `desired_count = 0` to create the AWS infrastructure and ECR repository without starting any tasks.
2. Run the ECR push script to upload the existing Docker image from Docker Desktop.
3. Change `desired_count` to 1 in `ecs.tf` and apply Terraform again to start the ECS task.

This prevents ECS from trying to pull a container image before it has been uploaded to ECR.

### 1. Update the configuration

Before running Terraform, update the following values for your own AWS account:

- In `main.tf`, replace the S3 backend bucket name with your own bucket. Use a dedicated state key for this project and keep the AWS region consistent across all files.
- In `route53.tf`, replace the hosted zone and record name with your own domain and subdomain.
- In both `push-to-ecr.sh` and `push-to-ecr.ps1`, replace the hardcoded AWS account ID with your own, or derive it at runtime with `aws sts get-caller-identity --query Account --output text`.

A recommended S3 backend configuration (replace the example bucket name):

```hcl
backend "s3" {
  bucket       = "your-terraform-state-bucket"
  key          = "freedoom/terraform.tfstate"
  region       = "us-east-1"
  encrypt      = true
  use_lockfile = true
}
```

Use a Terraform version that supports S3 lockfiles (1.10 or later) and grant access to the corresponding state and lock objects.

For the manual deployment process, leave the following line inside `resource "aws_ecs_service" "freedoom"` in `ecs.tf`:

```hcl
desired_count = 0
```

I recommend adding the listener dependency inside the ECS service resource so ECS is created after the target group is associated with the ALB listener:

```hcl
depends_on = [aws_alb_listener.fdoom-listener]
```

### 2. Verify the local Docker image

Start Docker Desktop and make sure the image is available under the Images tab. You can also verify it from the command line:

```bash
docker image ls freedoom
docker image inspect freedoom:latest
```

Optional local test:

```bash
docker run --rm -p 8080:80 freedoom:latest
```

Visit `http://localhost:8080` and confirm the application loads. Stop the container with Ctrl+C. Docker Desktop must remain running for the image upload.

### 3. Initialize and provision the infrastructure

Run these commands from the root project directory.

```bash
terraform init
terraform validate
terraform plan
terraform apply
```

Confirm that `desired_count = 0` in `ecs.tf`. Review the plan and approve the apply when prompted. This creates the AWS infrastructure, ECS service and ECR repository without starting any ECS tasks. Terraform creates the ECR repository, so pushing the image comes after this step.

### 4. Push the Docker image to Amazon ECR

On Linux, macOS or a compatible Bash shell on Windows:

```bash
bash push-to-ecr.sh
```

On Windows PowerShell:

```powershell
.\push-to-ecr.ps1
```

The script authenticates Docker with ECR, tags the local image for the account's ECR registry, and pushes it to the `freedoom` repository as `latest`.

Verify that the image is present:

```bash
aws ecr describe-images --repository-name freedoom --region us-east-1
```

### 5. Start the ECS Fargate service

After the image has been successfully uploaded to ECR, open `ecs.tf` and change the desired task count inside the ECS service resource from 0 to 1:

```hcl
desired_count = 1
```

Save the file and run Terraform again:

```bash
terraform plan
terraform apply
```

The ECS service should start one Fargate task using 0.25 vCPU and 512 MiB of memory. The task will pull the image from ECR and register its IP address with the ALB target group.

Keep `desired_count = 1` in the configuration while the application should remain running. To stop the task without destroying the infrastructure, change the count back to 0 and apply again.

### Optional automated deployment

The manual steps above are my usual deployment process. The repository also includes `depoly.sh`, an optional Bash script intended to automate the same three stages.

Before using this script, replace the literal task count in the ECS service resource with:

```hcl
desired_count = var.desired_count
```

The script passes `-var="desired_count=0"` for the first apply and `-var="desired_count=1"` for the second. These arguments only control the service when `ecs.tf` references the variable. With the manual hardcoded count, the script cannot start the ECS task as intended.

The script uses automatic approval for its initial apply. Review it first. For subsequent manual applies using the variable-based configuration, explicitly set the intended task count because the variable defaults to zero.

```bash
chmod +x push-to-ecr.sh
bash depoly.sh
```

## Testing and troubleshooting

Once the service is running:

1. In the ECS console, check that the task is in the RUNNING state.
2. In the EC2 console under Target Groups, verify that the registered target is healthy.
3. Check CloudWatch Logs under `/ecs/freedoom` for container startup messages and application errors.
4. Open the configured domain using HTTP, or use the ALB DNS name if you skipped Route 53.

Useful CLI checks:

```bash
aws ecs describe-services --cluster freedoom-cluster --services freedoom-service --region us-east-1
aws logs tail /ecs/freedoom --since 10m --region us-east-1
aws elbv2 describe-target-health --target-group-arn YOUR_TARGET_GROUP_ARN --region us-east-1
```

If a task fails to start, check ECR image availability, image architecture, the ECS task execution role, outbound connectivity and the task's stopped reason. If the ALB returns HTTP 503, check the task count, target health, container port and security group rules.

## What I learned

- Deploying and running Docker containers using ECS Fargate.
- Authenticating with ECR and managing container images.
- Using Terraform dependencies to connect networking, IAM, load balancing and container services.
- Integrating ECS with an Application Load Balancer using an IP-based target group.
- Restricting application ingress using security group references.
- Configuring custom DNS records and centralized application logging.
- Managing Terraform remote state and deploying in stages to avoid pulling an image before it exists.

## Future improvements

- Add a Dockerfile and image build instructions when the application source is available.
- Parameterize the region, Availability Zones, hosted zone and DNS record, and dynamically look up the AWS account ID.
- Add HTTPS with AWS Certificate Manager and redirect HTTP traffic to HTTPS.
- Move ECS tasks to private subnets with appropriate outbound connectivity or VPC endpoints, and distribute tasks across Availability Zones.
- Introduce immutable image tags and a GitHub Actions CI/CD pipeline using AWS OIDC authentication.
- Configure ECS Service Auto Scaling and CloudWatch alarms.

The current project is a learning environment. It uses HTTP and public subnets with public task IPs, and the task security group restricts inbound traffic to the ALB. It does not currently implement HTTPS, multi-AZ task placement, autoscaling or CI/CD.

## Clean up

AWS resources such as Fargate tasks, ALBs, ECR storage, public IPv4 addresses, CloudWatch Logs and Route 53 can incur charges. To avoid unnecessary costs, destroy this project's infrastructure when finished.

```bash
terraform plan -destroy
terraform destroy
```

If you switched to the optional variable-based workflow, you can pass the current intended task count using `-var="desired_count=1"`. Review the resources Terraform plans to delete before approving. The ECR repository is configured with `force_delete = true`, so destroying it also removes its images. The pre-existing S3 state bucket and Route 53 hosted zone are not created by this project and should remain in place.

## Security and GitHub

Before publishing, remove personal AWS account IDs, backend bucket names and any credentials from the public version of the configuration. Keep Terraform state and local variable files out of Git. Commit the provider lock file for consistent Terraform initialization.

Suggested `.gitignore`:

```gitignore
.terraform/
*.tfstate
*.tfstate.*
*.tfplan
tfplan
*.tfvars
*.tfvars.json
*.auto.tfvars
*.auto.tfvars.json
.terraform.tfstate.lock.info
crash.log
crash.*.log
.env
.env.*
*.pem
*.key
```

If you ever committed real AWS credentials, revoke or rotate them and remove them from Git history before publishing. Only publish application images, assets or source code that you have permission to redistribute.

## Author

**Tabish Ahmed**  
[LinkedIn](https://www.linkedin.com/in/tabish7777/) | [Online Resume](https://resume.bigbytecloud.com)

AWS cloud infrastructure, Terraform, networking and container deployment.
