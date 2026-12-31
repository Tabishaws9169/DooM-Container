
# Step 1: Authenticate Docker with Amazon ECR
cmd /c "aws ecr get-login-password --region us-east-1 | docker login --username AWS --password-stdin 162168467745.dkr.ecr.us-east-1.amazonaws.com"

# Step 2: Tag the local Freedoom image
docker tag freedoom:latest 162168467745.dkr.ecr.us-east-1.amazonaws.com/freedoom:latest

# Step 3: Push the image to Amazon ECR
docker push 162168467745.dkr.ecr.us-east-1.amazonaws.com/freedoom:latest
