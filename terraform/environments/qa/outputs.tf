output "vpc_id" {
  description = "QA VPC ID"
  value       = module.vpc.vpc_id
}

output "alb_dns_name" {
  description = "QA Application Load Balancer DNS"
  value       = module.alb.alb_dns_name
}

output "alb_url" {
  description = "QA Application URL"
  value       = "http://${module.alb.alb_dns_name}"
}
