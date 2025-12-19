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

variable "db_instance_type" {
  description = "EC2 instance type for database"
  type        = string
  default     = "t3.small"
}

variable "db_volume_size" {
  description = "Size of EBS volume for MySQL data (GB)"
  type        = number
  default     = 20
}

variable "key_name" {
  description = "SSH key pair name"
  type        = string
  default     = "visitor-counter-key"
}

variable "allowed_ssh_cidrs" {
  description = "List of CIDR blocks allowed for SSH"
  type        = list(string)
  default     = ["0.0.0.0/0"]  # CHANGE THIS TO YOUR IP
}

variable "db_root_password" {
  description = "MySQL root password"
  type        = string
  sensitive   = true
}

variable "db_password" {
  description = "MySQL application user password"
  type        = string
  sensitive   = true
}
