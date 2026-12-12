# -------------------------
# VPC
# -------------------------

resource "aws_vpc" "main" {
  cidr_block           = var.vpc_cidr
  enable_dns_support   = true
  enable_dns_hostnames = true

  tags = {
    Name = "${var.project_name}-vpc"
  }
}


# -------------------------
# Internet Gateway
# -------------------------

resource "aws_internet_gateway" "main" {
  vpc_id = aws_vpc.main.id

  tags = {
    Name = "${var.project_name}-igw"
  }
}


# -------------------------
# Subnets Configuration
# -------------------------

locals {
  subnets = {
    public-a = {
      cidr = "10.20.0.0/27"
      az   = "us-east-1a"
      type = "public"
    }

    public-b = {
      cidr = "10.20.0.32/27"
      az   = "us-east-1b"
      type = "public"
    }

    app-a = {
      cidr = "10.20.0.64/27"
      az   = "us-east-1a"
      type = "private-app"
    }

    app-b = {
      cidr = "10.20.0.96/27"
      az   = "us-east-1b"
      type = "private-app"
    }

    db-a = {
      cidr = "10.20.0.128/27"
      az   = "us-east-1a"
      type = "private-db"
    }

    db-b = {
      cidr = "10.20.0.160/27"
      az   = "us-east-1b"
      type = "private-db"
    }
  }
}


# -------------------------
# Create Subnets
# -------------------------

resource "aws_subnet" "main" {
  for_each = local.subnets

  vpc_id            = aws_vpc.main.id
  cidr_block        = each.value.cidr
  availability_zone = each.value.az

  map_public_ip_on_launch = each.value.type == "public"

  tags = {
    Name = "${var.project_name}-${each.key}"
    Type = each.value.type
  }
}
# -------------------------
# Public Route Table
# -------------------------

resource "aws_route_table" "public" {
  vpc_id = aws_vpc.main.id

  tags = {
    Name = "${var.project_name}-public-rt"
  }
}
# -------------------------
# Public Route
# -------------------------

resource "aws_route" "public_internet" {
  route_table_id         = aws_route_table.public.id
  destination_cidr_block = "0.0.0.0/0"
  gateway_id             = aws_internet_gateway.main.id
}
# -------------------------
# Public Route Table Association
# -------------------------

resource "aws_route_table_association" "public" {
  for_each = {
    public-a = aws_subnet.main["public-a"].id
    public-b = aws_subnet.main["public-b"].id
  }

  subnet_id      = each.value
  route_table_id = aws_route_table.public.id
}
# -------------------------
# Private App Route Table
# -------------------------

resource "aws_route_table" "private_app" {
  vpc_id = aws_vpc.main.id

  tags = {
    Name = "${var.project_name}-private-app-rt"
  }
}
# -------------------------
# Private App Route Table Association
# -------------------------

resource "aws_route_table_association" "private_app" {
  for_each = {
    app-a = aws_subnet.main["app-a"].id
    app-b = aws_subnet.main["app-b"].id
  }

  subnet_id      = each.value
  route_table_id = aws_route_table.private_app.id
}
# -------------------------
# Elastic IP for NAT Gateway
# -------------------------

resource "aws_eip" "nat" {
  domain = "vpc"

  tags = {
    Name = "${var.project_name}-nat-eip"
  }
}
# -------------------------
# NAT Gateway
# -------------------------

resource "aws_nat_gateway" "main" {
  allocation_id = aws_eip.nat.id
  subnet_id     = aws_subnet.main["public-a"].id

  tags = {
    Name = "${var.project_name}-nat-gateway"
  }

  depends_on = [
  aws_internet_gateway.main,
  aws_route.public_internet,
  aws_route_table_association.public
]
}
# -------------------------
# Private App Route
# -------------------------

resource "aws_route" "private_app_internet" {
  route_table_id         = aws_route_table.private_app.id
  destination_cidr_block = "0.0.0.0/0"
  nat_gateway_id         = aws_nat_gateway.main.id
}
# -------------------------
# Private DB Route Table
# -------------------------

resource "aws_route_table" "private_db" {
  vpc_id = aws_vpc.main.id

  tags = {
    Name = "${var.project_name}-private-db-rt"
  }
}
# -------------------------
# Private DB Route Table Association
# -------------------------

resource "aws_route_table_association" "private_db" {
  for_each = {
    db-a = aws_subnet.main["db-a"].id
    db-b = aws_subnet.main["db-b"].id
  }

  subnet_id      = each.value
  route_table_id = aws_route_table.private_db.id
}
# -------------------------
# ALB Security Group
# -------------------------

resource "aws_security_group" "alb" {
  name        = "${var.project_name}-alb-sg"
  description = "Security Group for Application Load Balancer"
  vpc_id      = aws_vpc.main.id

  # Allow HTTP Traffic
  ingress {
    from_port   = 80
    to_port     = 80
    protocol    = "tcp"
    cidr_blocks = ["0.0.0.0/0"]
  }

  # Allow HTTPS Traffic
  ingress {
    from_port   = 443
    to_port     = 443
    protocol    = "tcp"
    cidr_blocks = ["0.0.0.0/0"]
  }

  # Allow Outbound Traffic
  egress {
    from_port   = 0
    to_port     = 0
    protocol    = "-1"
    cidr_blocks = ["0.0.0.0/0"]
  }

  tags = {
    Name = "${var.project_name}-alb-sg"
  }
}
# -------------------------
# EC2 Security Group
# -------------------------

resource "aws_security_group" "ec2" {
  name        = "${var.project_name}-ec2-sg"
  description = "Security Group for EC2 Instances"
  vpc_id      = aws_vpc.main.id

  # Allow HTTP Traffic from ALB
  ingress {
    from_port       = 80
    to_port         = 80
    protocol        = "tcp"
    security_groups = [aws_security_group.alb.id]
  }

  # Allow Outbound Traffic
  egress {
    from_port   = 0
    to_port     = 0
    protocol    = "-1"
    cidr_blocks = ["0.0.0.0/0"]
  }

  tags = {
    Name = "${var.project_name}-ec2-sg"
  }
}
# -------------------------
# RDS Security Group
# -------------------------

resource "aws_security_group" "rds" {
  name        = "${var.project_name}-rds-sg"
  description = "Security Group for RDS Database"
  vpc_id      = aws_vpc.main.id

  # Allow MySQL Traffic from EC2
  ingress {
    from_port       = 3306
    to_port         = 3306
    protocol        = "tcp"
    security_groups = [aws_security_group.ec2.id]
  }

  # Allow Outbound Traffic
  egress {
    from_port   = 0
    to_port     = 0
    protocol    = "-1"
    cidr_blocks = ["0.0.0.0/0"]
  }

  tags = {
    Name = "${var.project_name}-rds-sg"
  }
}
# -------------------------
# RDS DB Subnet Group
# -------------------------

resource "aws_db_subnet_group" "main" {
  name        = "${var.project_name}-db-subnet-group"
  description = "Subnet Group for RDS Database"

  subnet_ids = [
    aws_subnet.main["db-a"].id,
    aws_subnet.main["db-b"].id
  ]

  tags = {
    Name = "${var.project_name}-db-subnet-group"
  }
}

# -------------------------
# Amazon Linux 2023 AMI
# -------------------------

data "aws_ami" "amazon_linux" {
  most_recent = true
  owners      = ["amazon"]

  filter {
    name   = "name"
    values = ["al2023-ami-2023.*-kernel-*-x86_64"]
  }

  filter {
    name   = "architecture"
    values = ["x86_64"]
  }

  filter {
    name   = "state"
    values = ["available"]
  }
}
# -------------------------
# EC2 Launch Template
# -------------------------

resource "aws_launch_template" "app" {
  name        = "${var.project_name}-launch-template"
  description = "Launch Template for Web Application"

  image_id      = data.aws_ami.amazon_linux.id
  instance_type = var.instance_type

  vpc_security_group_ids = [
    aws_security_group.ec2.id
  ]

  user_data = base64encode(<<-EOF
    #!/bin/bash

    dnf install -y httpd

    systemctl enable httpd
    systemctl start httpd

    cat > /var/www/html/index.html <<'HTML'
    <!DOCTYPE html>
    <html>
      <head>
        <title>Scalable Web Application</title>
      </head>
      <body>
        <h1>Welcome to Scalable Web Application</h1>
        <p>Served by Amazon EC2</p>
      </body>
    </html>
    HTML
  EOF
  )

  metadata_options {
    http_endpoint = "enabled"
    http_tokens   = "required"
  }

  tag_specifications {
    resource_type = "instance"

    tags = {
      Name = "${var.project_name}-app-instance"
    }
  }
}
# -------------------------
# Auto Scaling Group
# -------------------------

resource "aws_autoscaling_group" "app" {
  name = "${var.project_name}-asg"

  min_size         = var.min_size
  max_size         = var.max_size
  desired_capacity = var.desired_capacity

  vpc_zone_identifier = [
    aws_subnet.main["app-a"].id,
    aws_subnet.main["app-b"].id
  ]
target_group_arns = [
  aws_lb_target_group.app.arn
]
  health_check_type = "ELB"
  health_check_grace_period = 300

  launch_template {
    id      = aws_launch_template.app.id
    version = "$Latest"
  }

  tag {
    key                 = "Project"
    value               = var.project_name
    propagate_at_launch = true
  }
}
# -------------------------
# Auto Scaling Policy
# -------------------------

resource "aws_autoscaling_policy" "cpu_target_tracking" {
  name                   = "${var.project_name}-cpu-scaling-policy"
  autoscaling_group_name = aws_autoscaling_group.app.name
  policy_type            = "TargetTrackingScaling"

  estimated_instance_warmup = 300

  target_tracking_configuration {
    predefined_metric_specification {
      predefined_metric_type = "ASGAverageCPUUtilization"
    }

    target_value = 50.0
  }
}

resource "aws_db_instance" "main" {
  identifier = "${var.project_name}-database"

  engine         = "mysql"
  engine_version = "8.0"

  instance_class = "db.t3.micro"

  allocated_storage = 20
  storage_type      = "gp3"

  username = "admin"
  password = var.db_password

  db_name = "webapp"

  db_subnet_group_name   = aws_db_subnet_group.main.name
  vpc_security_group_ids = [aws_security_group.rds.id]

  multi_az            = true
  publicly_accessible = false

  backup_retention_period = 7
  storage_encrypted       = true

  skip_final_snapshot = true

  tags = {
    Name = "${var.project_name}-database"
  }
}
# -------------------------
# ALB Target Group
# -------------------------

resource "aws_lb_target_group" "app" {
  name        = "${var.project_name}-tg"
  port        = 80
  protocol    = "HTTP"
  target_type = "instance"
  vpc_id      = aws_vpc.main.id

  health_check {
    enabled             = true
    path                = "/"
    protocol            = "HTTP"
    matcher             = "200"
    interval            = 30
    timeout             = 5
    healthy_threshold   = 2
    unhealthy_threshold = 3
  }

  tags = {
    Name = "${var.project_name}-target-group"
  }
}
# -------------------------
# Application Load Balancer
# -------------------------

resource "aws_lb" "app" {
  name               = "${var.project_name}-alb"
  internal           = false
  load_balancer_type = "application"
  security_groups    = [aws_security_group.alb.id]

  subnets = [
    aws_subnet.main["public-a"].id,
    aws_subnet.main["public-b"].id
  ]

  enable_deletion_protection = false

  tags = {
    Name = "${var.project_name}-alb"
  }
}
# =========================
# ALB HTTP Listener
# =========================

resource "aws_lb_listener" "http" {
  load_balancer_arn = aws_lb.app.arn

  port     = 80
  protocol = "HTTP"

  default_action {
    type             = "forward"
    target_group_arn = aws_lb_target_group.app.arn
  }
}
# =========================
# SNS - Notifications
# =========================

resource "aws_sns_topic" "alerts" {
  name = "${var.project_name}-alerts"

  tags = {
    Name = "${var.project_name}-alerts"
  }
}
# SNS Email Subscription

resource "aws_sns_topic_subscription" "email" {
  topic_arn = aws_sns_topic.alerts.arn
  protocol  = "email"
  endpoint  = var.notification_email
}
# =========================
# CloudWatch - CPU Alarm
# =========================

resource "aws_cloudwatch_metric_alarm" "high_cpu" {
  alarm_name          = "${var.project_name}-high-cpu"
  comparison_operator = "GreaterThanThreshold"

  evaluation_periods = 2
  metric_name        = "CPUUtilization"
  namespace          = "AWS/EC2"
  period             = 300
  statistic          = "Average"

  threshold = 70

  dimensions = {
    AutoScalingGroupName = aws_autoscaling_group.app.name
  }

  alarm_description = "Alert when average EC2 CPU exceeds 70%"

  alarm_actions = [
    aws_sns_topic.alerts.arn
  ]
}
# =========================
# CloudWatch Dashboard
# =========================

resource "aws_cloudwatch_dashboard" "main" {
  dashboard_name = "${var.project_name}-dashboard"

  dashboard_body = jsonencode({
    widgets = [
      {
        type   = "metric"
        width  = 12
        height = 6

        properties = {
          title  = "EC2 CPU Utilization"
          region = "us-east-1"

          metrics = [
            [
              "AWS/EC2",
              "CPUUtilization",
              "AutoScalingGroupName",
              aws_autoscaling_group.app.name
            ]
          ]

          period = 300
          stat   = "Average"
          view   = "timeSeries"
        }
      }
    ]
  })
}