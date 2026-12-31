
#!/bin/bash

# Stop if any command fails
set -euo pipefail

echo "Authenticating with Amazon ECR..."

aws ecr get-login-password --region us-east-1 | \
docker login --username AWS --password-stdin 162168467745.dkr.ecr.us-east-1.amazonaws.com

echo "Tagging Freedoom image..."

docker tag freedoom:latest 162168467745.dkr.ecr.us-east-1.amazonaws.com/freedoom:latest

echo "Pushing Freedoom image to ECR..."

docker push 162168467745.dkr.ecr.us-east-1.amazonaws.com/freedoom:latest

echo "Successfully pushed Freedoom image to ECR!"
