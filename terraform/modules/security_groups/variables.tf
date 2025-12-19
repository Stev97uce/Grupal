variable "project_name" {
  description = "Project name"
  type        = string
}

variable "environment" {
  description = "Environment name"
  type        = string
}

variable "vpc_id" {
  description = "VPC ID"
  type        = string
}

variable "allowed_ssh_cidrs" {
  description = "List of CIDR blocks allowed for SSH access"
  type        = list(string)
}

variable "qa_environment" {
  description = "Is this the QA environment?"
  type        = bool
  default     = false
}

variable "prod_app_sg_id" {
  description = "Production app security group ID (for database access)"
  type        = string
  default     = ""
}
