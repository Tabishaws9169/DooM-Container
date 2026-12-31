terraform {
  backend "s3" {
    bucket = "eric-taylor-terraform-bucket"
    key    = "freedoom.tfstate"
    region = "us-east-1"

  }
  required_providers {
    aws = {
      source  = "hashicorp/aws"
      version = "~>6"
    }
  }
}
provider "aws" {
  region = "us-east-1"
}
resource "aws_ecr_repository" "freedoom" {
  name                 = "freedoom"
  image_tag_mutability = "MUTABLE" # Allows overwriting existing image tags (use MUTABLE if needed)
  force_delete         = true
  image_scanning_configuration {
    scan_on_push = true # Automatically scans images for vulnerabilities on push
  }
  tags = {
    Name = "DOOM-Repository"
  }
}






