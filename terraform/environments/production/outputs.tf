output "vpc_id" {
  description = "Production VPC ID"
  value       = module.vpc.vpc_id
}

output "alb_dns_name" {
  description = "Production Application Load Balancer DNS"
  value       = module.alb.alb_dns_name
}

output "alb_url" {
  description = "Production Application URL"
  value       = "http://${module.alb.alb_dns_name}"
}
