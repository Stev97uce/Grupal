output "database_instance_id" {
  description = "Database EC2 instance ID"
  value       = aws_instance.database.id
}

output "database_private_ip" {
  description = "Database private IP (use this in QA/Production configs)"
  value       = aws_instance.database.private_ip
}

output "database_public_ip" {
  description = "Database public IP (for admin access)"
  value       = aws_instance.database.public_ip
}

output "database_vpc_id" {
  description = "Database VPC ID"
  value       = aws_vpc.database.id
}

output "connection_string" {
  description = "MySQL connection example"
  value       = "mysql -h ${aws_instance.database.private_ip} -u appuser -p visitor_counter"
  sensitive   = true
}
