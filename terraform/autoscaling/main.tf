#create target group for production asg
# Creating load balancer Target Group for production asg
resource "aws_lb_target_group" "lb-tg-production" {
  name     = "${var.name}-lb"
  port     = 8080
  protocol = "HTTP"
  vpc_id   = data.terraform_remote_state.network.outputs.vpc_id

  health_check {
    interval            = 30
    timeout             = 10
    healthy_threshold   = 3
    unhealthy_threshold = 5
    path                = "/actuator/health/liveness"
    matcher             = "200"

  }
}

# Creating Application Load Balancer for production asg
resource "aws_lb" "alb-production" {
  name                       = "${var.name}-asg-production-alb"
  internal                   = false
  load_balancer_type         = "application"
  security_groups            = [aws_security_group.alb-sg.id]
  subnets                    = [data.terraform_remote_state.network.outputs.public_subnet_ids[0], data.terraform_remote_state.network.outputs.public_subnet_ids[1]]
  enable_deletion_protection = false

  tags = {
    Name = "${var.name}-alb"
  }
}


#Creating Load Balancer Listener for https
resource "aws_lb_listener" "lb_lsnr-https" {
  load_balancer_arn = aws_lb.alb-production.arn
  port              = 443
  protocol          = "HTTPS"
  ssl_policy        = "ELBSecurityPolicy-TLS13-1-2-2021-06"
  certificate_arn   = data.terraform_remote_state.acm.outputs.acm_certificate_arn

  default_action {
    type             = "forward"
    target_group_arn = aws_lb_target_group.lb-tg-production.arn
  }
}
# Creating Load Balancer Listener for http
resource "aws_lb_listener" "lb_lsnr-http" {
  load_balancer_arn = aws_lb.alb-production.arn
  port              = 80
  protocol          = "HTTP"

  default_action {
    type = "redirect"
    redirect {
      port        = "443"
      protocol    = "HTTPS"
      status_code = "HTTP_301"
    }
  }
}


# Create Launch Template
resource "aws_launch_template" "production_lt" {
  image_id      = "ami-07e2228b15c924cbb"
  instance_type = "t2.large"
  vpc_security_group_ids = [
    aws_security_group.production-sg.id,
    data.terraform_remote_state.network.outputs.application_security_group_id
  ]
  key_name = var.keypair

  iam_instance_profile {
    name = "team11-bankapp-app-profile"
  }

  user_data = base64encode(templatefile("${path.module}/user_data.sh.tpl", {
    region       = "eu-west-3"
    image        = var.app_image
    db_secret_id = "team11/rds/bankapp-credentials"
  }))
}

#Create AutoScaling Group
resource "aws_autoscaling_group" "production-asg" {
  name                      = "${var.name}-production-asg"
  desired_capacity          = 1
  max_size                  = 3
  min_size                  = 1
  health_check_grace_period = 300
  health_check_type         = "ELB"
  force_delete              = true
  vpc_zone_identifier       = [data.terraform_remote_state.network.outputs.private_subnet_ids[0], data.terraform_remote_state.network.outputs.private_subnet_ids[1]]
  target_group_arns         = [aws_lb_target_group.lb-tg-production.arn]
  launch_template {
    id = aws_launch_template.production_lt.id
  }
  tag {
    key                 = "Name"
    value               = "${var.name}-production-asg"
    propagate_at_launch = true
  }
}

#Create ASG Policy
resource "aws_autoscaling_policy" "production-asg-policy" {
  name                   = "${var.name}-production-asg-policy"
  policy_type            = "TargetTrackingScaling"
  autoscaling_group_name = aws_autoscaling_group.production-asg.id
  target_tracking_configuration {
    predefined_metric_specification {
      predefined_metric_type = "ASGAverageCPUUtilization"
    }
    target_value = 50.0
  }
}

resource "aws_security_group" "alb-sg" {
  name   = "${var.name}-alb-sg"
  vpc_id = data.terraform_remote_state.network.outputs.vpc_id

  ingress {
    from_port   = 80
    to_port     = 80
    protocol    = "tcp"
    cidr_blocks = ["0.0.0.0/0"]
  }

  ingress {
    from_port   = 443
    to_port     = 443
    protocol    = "tcp"
    cidr_blocks = ["0.0.0.0/0"]
  }
  egress {
    from_port   = 0
    to_port     = 0
    protocol    = "-1"
    cidr_blocks = ["0.0.0.0/0"]
  }
}

resource "aws_security_group" "production-sg" {
  name   = "${var.name}-production-sg"
  vpc_id = data.terraform_remote_state.network.outputs.vpc_id

  ingress {
    from_port       = 8080
    to_port         = 8080
    protocol        = "tcp"
    security_groups = [aws_security_group.alb-sg.id]
  }
  ingress {
    from_port       = 22
    to_port         = 22
    protocol        = "tcp"
    security_groups = [data.terraform_remote_state.network.outputs.bastion_security_group_id]
  }
  egress {
    from_port   = 0
    to_port     = 0
    protocol    = "-1"
    cidr_blocks = ["0.0.0.0/0"]
  }
}