# ECS Cluster
resource "aws_ecs_cluster" "freedoom" {
  name = "freedoom-cluster"

  tags = {
    Name = "Freedoom-Cluster"
  }
}
# IAM Role - ECS Task Execution
resource "aws_iam_role" "ecs_execution_role" { # creating a role to that ecs will assune
  name = "freedoom-ecs-execution-role"

  assume_role_policy = jsonencode({ # this is the policy we are using: AmazonECSTaskExecutionRolePolicy
    Version = "2012-10-17"
    Statement = [
      {
        Effect = "Allow"
        Principal = {
          Service = "ecs-tasks.amazonaws.com"
        }
        Action = "sts:AssumeRole"
      }
    ]
  })
  tags = {
    Name = "Freedoom-ECS-Execution-Role"
  }
}
# Attach AWS-managed ECS execution policy
resource "aws_iam_role_policy_attachment" "ecs_execution_policy" {
  role       = aws_iam_role.ecs_execution_role.name # note .name in the end of this: "aws_iam_role" "ecs_execution_role"
  policy_arn = "arn:aws:iam::aws:policy/service-role/AmazonECSTaskExecutionRolePolicy"
}


# ECS Fargate Task Definition

resource "aws_ecs_task_definition" "freedoom" {
  family                   = "freedoom-task"
  network_mode             = "awsvpc"
  requires_compatibilities = ["FARGATE"]

  cpu    = "256"
  memory = "512"

  execution_role_arn = aws_iam_role.ecs_execution_role.arn

  container_definitions = jsonencode([
    {
      name      = "freedoom"
      image     = "${aws_ecr_repository.freedoom.repository_url}:latest"
      essential = true

      portMappings = [
        {
          containerPort = 80
          hostPort      = 80
          protocol      = "tcp"
        }
      ]

      logConfiguration = {
        logDriver = "awslogs"

        options = {
          "awslogs-group"         = aws_cloudwatch_log_group.freedoom.name
          "awslogs-region"        = "us-east-1"
          "awslogs-stream-prefix" = "ecs"
        }
      }
    }
  ])

  depends_on = [
    aws_iam_role_policy_attachment.ecs_execution_policy
  ]

  tags = {
    Name = "Freedoom-Task-Definition"
  }
}
# ECS Fargate Service
resource "aws_ecs_service" "freedoom" {
  name            = "freedoom-service"
  cluster         = aws_ecs_cluster.freedoom.id
  task_definition = aws_ecs_task_definition.freedoom.arn
  launch_type     = "FARGATE"
 # desired_count   = var.desired_count
 desired_count   = var.desired_count

  network_configuration {
    subnets = [
      aws_subnet.freedoom_public.id
    ]

    security_groups = [
      aws_security_group.doom-sg.id
    ]

    assign_public_ip = true
  }

  tags = {
    Name = "Freedoom-ECS-Service"
  }
  load_balancer {
    target_group_arn = aws_lb_target_group.doom-tg.arn
    container_name   = "freedoom"
    container_port   = 80
  }

}
