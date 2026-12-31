set -euo pipefail
set -x
terraform init

echo "=================================="
echo "STEP 1: Creating infrastructure"
echo "=================================="

terraform apply --auto-approve -var="desired_count=0"

echo "=================================="
echo "STEP 2: Pushing Docker image to ECR"
echo "=================================="

./push-to-ecr.sh

echo "=================================="
echo "STEP 3: Starting ECS service"
echo "=================================="

terraform apply -var="desired_count=1"

echo "=================================="
echo "DEPLOYMENT COMPLETE!"
echo "=================================="
