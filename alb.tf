# load balancer
resource "aws_lb" "lb-doom" {
  name                       = "freedoom-alb"
  internal                   = false
  load_balancer_type         = "application"
  security_groups            = [aws_security_group.alb_sg.id]
  subnets                    = [aws_subnet.freedoom_public-2.id, aws_subnet.freedoom_public.id]
  enable_deletion_protection = false


  tags = {
    Name = "ALB for Free Doom"
  }
}
# target group
resource "aws_lb_target_group" "doom-tg" {
  name        = "freedoom-target-group"
  port        = 80
  protocol    = "HTTP"
  vpc_id      = aws_vpc.doom-vpc.id
  target_type = "ip"

  health_check {
    enabled             = true
    path                = "/"
    protocol            = "HTTP"
    matcher             = "200-399"
    interval            = 30
    timeout             = 5
    healthy_threshold   = 2
    unhealthy_threshold = 2
  }

  tags = {
    Name = "fdoom-tg"
  }
}
# listener
resource "aws_alb_listener" "fdoom-listener" {
  load_balancer_arn = aws_lb.lb-doom.arn
  port              = 80
  protocol          = "HTTP"

  default_action {
    type             = "forward"
    target_group_arn = aws_lb_target_group.doom-tg.arn
  }
}