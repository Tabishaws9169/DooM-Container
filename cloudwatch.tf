
# CloudWatch Log Group

resource "aws_cloudwatch_log_group" "freedoom" {
  name              = "/ecs/freedoom"
  retention_in_days = 7

  tags = {
    Name = "Freedoom-Logs"
  }
}
