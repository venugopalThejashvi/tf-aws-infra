# outputs.tf

output "vpc_id" {
  description = "ID of the VPC"
  value       = aws_vpc.main_vpc.id
}

output "public_subnet_ids" {
  description = "IDs of the public subnets"
  value       = aws_subnet.public[*].id
}

output "private_subnet_ids" {
  description = "IDs of the private subnets"
  value       = aws_subnet.private[*].id
}

output "internet_gateway_id" {
  description = "ID of the internet gateway"
  value       = aws_internet_gateway.igw.id
}

output "rds_endpoint" {
  description = "Endpoint for RDS instance"
  value       = aws_db_instance.rds_instance.endpoint
}
output "load_balancer_dns" {
  value = aws_lb.webapp_lb.dns_name
}

output "domain" {
  value = "${var.aws_profile}.${var.domain_name}"
}