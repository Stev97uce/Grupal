variable "aws_region" {
  description = "AWS region"
  type        = string
  default     = "us-east-1"
}

variable "project_name" {
  description = "Project name"
  type        = string
  default     = "visitor-counter"
}

variable "instance_type" {
  description = "EC2 instance type"
  type        = string
  default     = "t3.micro"
}

variable "key_name" {
  description = "SSH key pair name"
  type        = string
  default     = "visitor-counter-key"
}

variable "dockerhub_username" {
  description = "DockerHub username"
  type        = string
  default     = "stevxd97"
}

variable "allowed_ssh_cidrs" {
  description = "List of CIDR blocks allowed for SSH"
  type        = list(string)
  default     = ["0.0.0.0/0"]  # CHANGE THIS TO YOUR IP
}

variable "db_host" {
  description = "Database host (private IP of database EC2)"
  type        = string
}

variable "db_password" {
  description = "Database password"
  type        = string
  sensitive   = true
}
