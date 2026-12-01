locals {
  name = "nova-${var.environment}"
}
resource "aws_security_group" "alb" {
  name_prefix = "${local.name}-alb-"
  description = "Entree HTTP du portail"
  vpc_id      = var.vpc_id
}
resource "aws_security_group" "web" {
  name_prefix = "${local.name}-web-"
  description = "Cibles du portail"
  vpc_id      = var.vpc_id
  ingress {
    description     = "HTTP depuis le load balancer"
    protocol        = "tcp"
    from_port       = 80
    to_port         = 80
    security_groups = [aws_security_group.alb.id]
  }
  egress {
    description = "Depots AL2023 et services AWS"
    protocol    = "tcp"
    from_port   = 443
    to_port     = 443
    cidr_blocks = ["0.0.0.0/0"]
  }
}
resource "aws_vpc_security_group_ingress_rule" "public_http" {
  security_group_id = aws_security_group.alb.id
  description       = "Consultation publique du portail"
  ip_protocol       = "tcp"
  from_port         = 80
  to_port           = 80
  cidr_ipv4         = "0.0.0.0/0"
}
resource "aws_vpc_security_group_egress_rule" "forward" {
  security_group_id            = aws_security_group.alb.id
  description                  = "Requetes et sondes vers le serveur web"
  referenced_security_group_id = aws_security_group.web.id
  ip_protocol                  = "tcp"
  from_port                    = 80
  to_port                      = 80
}
resource "aws_lb" "web" {
  name                       = local.name
  internal                   = false
  load_balancer_type         = "application"
  drop_invalid_header_fields = true
  security_groups            = [aws_security_group.alb.id]
  subnets                    = var.subnet_ids
}
resource "aws_lb_target_group" "web" {
  name     = local.name
  vpc_id   = var.vpc_id
  protocol = "HTTP"
  port     = 80
  health_check {
    path                = "/"
    matcher             = "200"
    interval            = 15
    timeout             = 5
    healthy_threshold   = 2
    unhealthy_threshold = 3
  }
}
resource "aws_lb_listener" "http" {
  load_balancer_arn = aws_lb.web.arn
  port              = 80
  protocol          = "HTTP"
  default_action {
    type             = "forward"
    target_group_arn = aws_lb_target_group.web.arn
  }
}
resource "aws_launch_template" "web" {
  name_prefix   = "${local.name}-"
  image_id      = var.ami_id
  instance_type = var.instance_type
  user_data = base64encode(templatefile("${path.module}/bootstrap.sh", {
    environment    = var.environment
    parameter_name = var.parameter_name
    edition        = var.edition
    revision       = var.secret_revision
  }))
  iam_instance_profile {
    name = var.instance_profile_name
  }
  metadata_options {
    http_endpoint               = "enabled"
    http_tokens                 = "required"
    http_put_response_hop_limit = 1
  }
  vpc_security_group_ids = [aws_security_group.web.id]
  block_device_mappings {
    device_name = "/dev/xvda"
    ebs {
      encrypted             = true
      volume_type           = "gp3"
      delete_on_termination = true
    }
  }
}
resource "aws_autoscaling_group" "web" {
  name_prefix               = "${local.name}-"
  min_size                  = 2
  desired_capacity          = 2
  min_elb_capacity          = 2
  max_size                  = 3
  vpc_zone_identifier       = var.subnet_ids
  health_check_type         = "ELB"
  health_check_grace_period = 300
  target_group_arns         = [aws_lb_target_group.web.arn]
  depends_on                = [aws_lb_listener.http, aws_vpc_security_group_egress_rule.forward]
  launch_template {
    id      = aws_launch_template.web.id
    version = aws_launch_template.web.latest_version
  }
  # Le Learner Lab refuse StartInstanceRefresh. Garder l'ancien groupe
  # pendant la mise en service du nouveau, avec le même groupe cible.
  lifecycle {
    create_before_destroy = true
    replace_triggered_by  = [aws_launch_template.web.latest_version]
  }
  tag {
    key                 = "Name"
    value               = local.name
    propagate_at_launch = true
  }
}
