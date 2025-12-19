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

# Create a separate VPC for Database (isolated)
resource "aws_vpc" "database" {
  cidr_block           = "10.3.0.0/16"
  enable_dns_hostnames = true
  enable_dns_support   = true

  tags = {
    Name        = "${var.project_name}-database-vpc"
    Environment = "shared"
  }
}

# Internet Gateway for updates
resource "aws_internet_gateway" "database" {
  vpc_id = aws_vpc.database.id

  tags = {
    Name        = "${var.project_name}-database-igw"
    Environment = "shared"
  }
}

# Public Subnet for Database EC2
resource "aws_subnet" "database" {
  vpc_id                  = aws_vpc.database.id
  cidr_block              = "10.3.1.0/24"
  availability_zone       = "${var.aws_region}a"
  map_public_ip_on_launch = true

  tags = {
    Name        = "${var.project_name}-database-subnet"
    Environment = "shared"
  }
}

# Route Table
resource "aws_route_table" "database" {
  vpc_id = aws_vpc.database.id

  route {
    cidr_block = "0.0.0.0/0"
    gateway_id = aws_internet_gateway.database.id
  }

  tags = {
    Name        = "${var.project_name}-database-rt"
    Environment = "shared"
  }
}

resource "aws_route_table_association" "database" {
  subnet_id      = aws_subnet.database.id
  route_table_id = aws_route_table.database.id
}

# Security Group for Database
resource "aws_security_group" "database" {
  name        = "${var.project_name}-database-sg"
  description = "Security group for MySQL database"
  vpc_id      = aws_vpc.database.id

  ingress {
    description = "MySQL from QA VPC"
    from_port   = 3306
    to_port     = 3306
    protocol    = "tcp"
    cidr_blocks = ["10.1.0.0/16"]  # QA VPC CIDR
  }

  ingress {
    description = "MySQL from Production VPC"
    from_port   = 3306
    to_port     = 3306
    protocol    = "tcp"
    cidr_blocks = ["10.2.0.0/16"]  # Production VPC CIDR
  }

  ingress {
    description = "SSH from admin"
    from_port   = 22
    to_port     = 22
    protocol    = "tcp"
    cidr_blocks = var.allowed_ssh_cidrs
  }

  egress {
    description = "Allow all outbound traffic"
    from_port   = 0
    to_port     = 0
    protocol    = "-1"
    cidr_blocks = ["0.0.0.0/0"]
  }

  tags = {
    Name        = "${var.project_name}-database-sg"
    Environment = "shared"
  }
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

# EBS Volume for MySQL data (persistent storage)
resource "aws_ebs_volume" "mysql_data" {
  availability_zone = "${var.aws_region}a"
  size              = var.db_volume_size
  type              = "gp3"
  encrypted         = true

  tags = {
    Name        = "${var.project_name}-mysql-data"
    Environment = "shared"
  }
}

# Database EC2 Instance
resource "aws_instance" "database" {
  ami           = data.aws_ami.amazon_linux_2023.id
  instance_type = var.db_instance_type
  key_name      = var.key_name
  subnet_id     = aws_subnet.database.id

  vpc_security_group_ids = [aws_security_group.database.id]

  user_data = base64encode(templatefile("${path.module}/user-data-db.sh", {
    db_root_password = var.db_root_password
    db_password      = var.db_password
  }))

  monitoring = true

  root_block_device {
    volume_size           = 20
    volume_type           = "gp3"
    delete_on_termination = true
    encrypted             = true
  }

  tags = {
    Name        = "${var.project_name}-database"
    Environment = "shared"
    Role        = "database"
  }

  lifecycle {
    ignore_changes = [ami]
  }
}

# Attach EBS Volume to Database Instance
resource "aws_volume_attachment" "mysql_data" {
  device_name = "/dev/sdf"
  volume_id   = aws_ebs_volume.mysql_data.id
  instance_id = aws_instance.database.id
}
