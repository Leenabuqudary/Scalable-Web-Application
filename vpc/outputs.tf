# -------------------------
# VPC Output
# -------------------------

output "vpc_id" {
  description = "ID of the project VPC"
  value       = aws_vpc.main.id
}
# -------------------------
# Subnets Outputs
# -------------------------

output "public_subnet_ids" {
  description = "IDs of Public Subnets"
  value = [
    aws_subnet.main["public-a"].id,
    aws_subnet.main["public-b"].id
  ]
}

output "private_app_subnet_ids" {
  description = "IDs of Private App Subnets"
  value = [
    aws_subnet.main["app-a"].id,
    aws_subnet.main["app-b"].id
  ]
}

output "private_db_subnet_ids" {
  description = "IDs of Private DB Subnets"
  value = [
    aws_subnet.main["db-a"].id,
    aws_subnet.main["db-b"].id
  ]
}
# -------------------------
# NAT Gateway Output
# -------------------------

output "nat_gateway_id" {
  description = "ID of NAT Gateway"
  value       = aws_nat_gateway.main.id
}
# -------------------------
# ALB Output
# -------------------------

output "alb_dns_name" {
  description = "DNS name of the Application Load Balancer"
  value       = aws_lb.app.dns_name
}
# -------------------------
# Auto Scaling Output
# -------------------------

output "autoscaling_group_name" {
  description = "Name of the Auto Scaling Group"
  value       = aws_autoscaling_group.app.name
}
# -------------------------
# RDS Output
# -------------------------

output "rds_endpoint" {
  description = "Endpoint of the RDS Database"
  value       = aws_db_instance.main.endpoint
}