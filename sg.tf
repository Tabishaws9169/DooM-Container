resource "aws_security_group" "doom-sg" {
  name        = "doom"
  description = "security group for doom"
  vpc_id      = aws_vpc.doom-vpc.id

  ingress {
    from_port       = 80
    to_port         = 80
    protocol        = "tcp"
    security_groups = [aws_security_group.alb_sg.id]
  }

  egress {
    protocol    = "-1"
    from_port   = 0
    to_port     = 0
    cidr_blocks = ["0.0.0.0/0"]
  }
  tags = {
    Name = "doom security group"
  }
}

# for ALB

resource "aws_security_group" "alb_sg" {
  name        = "freedoom-alb-sg"
  description = "Allow public HTTP traffic to the Freedoom ALB"
  vpc_id      = aws_vpc.doom-vpc.id

  # Allow visitors to access the ALB over HTTP
  ingress {
    description = "Allow HTTP from the internet"
    from_port   = 80
    to_port     = 80
    protocol    = "tcp"
    cidr_blocks = ["0.0.0.0/0"]
  }

  # Allow outbound traffic
  egress {
    from_port   = 0
    to_port     = 0
    protocol    = "-1"
    cidr_blocks = ["0.0.0.0/0"]
  }

  tags = {
    Name = "Freedoom-ALB-SG"
  }
}
