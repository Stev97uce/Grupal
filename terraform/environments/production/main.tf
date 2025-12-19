terraform {
  required_version = ">= 1.0"
  
  required_providers {
    aws = {
      source  = "hashicorp/aws"
      version = "~> 5.0"
    }
  }
}

provider "aws" {
  region = var.aws_region
}

# VPC Module
module "vpc" {
  source = "../../modules/vpc"

  project_name         = var.project_name
  environment          = "production"
  vpc_cidr             = "10.2.0.0/16"
  availability_zones   = ["${var.aws_region}a", "${var.aws_region}b"]
  public_subnet_cidrs  = ["10.2.1.0/24", "10.2.2.0/24"]
  private_subnet_cidrs = ["10.2.10.0/24", "10.2.11.0/24"]
}

# Security Groups Module
module "security_groups" {
  source = "../../modules/security_groups"

  project_name       = var.project_name
  environment        = "production"
  vpc_id             = module.vpc.vpc_id
  allowed_ssh_cidrs  = var.allowed_ssh_cidrs
  qa_environment     = false
}

# Application Load Balancer Module
module "alb" {
  source = "../../modules/alb"

  project_name       = var.project_name
  environment        = "production"
  vpc_id             = module.vpc.vpc_id
  public_subnet_ids  = module.vpc.public_subnet_ids
  alb_sg_id          = module.security_groups.alb_sg_id
}

# Get latest Amazon Linux 2023 AMI
data "aws_ami" "amazon_linux_2023" {
  most_recent = true
  owners      = ["amazon"]

  filter {
    name   = "name"
    values = ["al2023-ami-*-x86_64"]
  }

  filter {
    name   = "virtualization-type"
    values = ["hvm"]
  }
}

# Launch Template for Production Application Instances
resource "aws_launch_template" "prod_app" {
  name_prefix   = "${var.project_name}-prod-app-lt-"
  image_id      = data.aws_ami.amazon_linux_2023.id
  instance_type = var.instance_type
  key_name      = var.key_name

  vpc_security_group_ids = [module.security_groups.app_sg_id]

  user_data = base64encode(templatefile("${path.module}/user-data-app.sh", {
    environment        = "production"
    dockerhub_username = var.dockerhub_username
    db_host            = var.db_host
    db_password        = var.db_password
  }))

  monitoring {
    enabled = true
  }

  metadata_options {
    http_endpoint               = "enabled"
    http_tokens                 = "required"
    http_put_response_hop_limit = 1
  }

  tag_specifications {
    resource_type = "instance"
    tags = {
      Name        = "${var.project_name}-prod-app-instance"
      Environment = "production"
    }
  }

  lifecycle {
    create_before_destroy = true
  }
}

# Auto Scaling Group for Production
resource "aws_autoscaling_group" "prod_app" {
  name                = "${var.project_name}-prod-app-asg"
  vpc_zone_identifier = module.vpc.public_subnet_ids
  target_group_arns   = [module.alb.target_group_arn]
  health_check_type   = "ELB"
  health_check_grace_period = 300

  min_size         = 2
  max_size         = 2
  desired_capacity = 2

  launch_template {
    id      = aws_launch_template.prod_app.id
    version = "$Latest"
  }

  enabled_metrics = [
    "GroupDesiredCapacity",
    "GroupInServiceInstances",
    "GroupMaxSize",
    "GroupMinSize",
    "GroupTotalInstances"
  ]

  tag {
    key                 = "Name"
    value               = "${var.project_name}-prod-app-asg-instance"
    propagate_at_launch = true
  }

  tag {
    key                 = "Environment"
    value               = "production"
    propagate_at_launch = true
  }

  lifecycle {
    create_before_destroy = true
    ignore_changes        = [desired_capacity]
  }
}
