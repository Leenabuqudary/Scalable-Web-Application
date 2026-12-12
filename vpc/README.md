# Scalable Web Application with ALB and Auto Scaling

## Project Description
Deploy a scalable web application on AWS using EC2 instances within a VPC that has public and private subnets across two Availability Zones. An Application Load Balancer (ALB) receives HTTP requests and forwards them to application instances in private subnets. An Auto Scaling Group (ASG) uses target tracking to adjust the number of EC2 instances based on CPU utilization. An Amazon RDS for MySQL database runs in private subnets with Multi-AZ enabled, while Amazon CloudWatch monitors CPU utilization and sends alarm notifications through Amazon SNS.

## AWS Services
- VPC
- Public and Private Subnets
- Internet Gateway
- NAT Gateway
- Security Groups
- EC2
- Auto Scaling Group
- Application Load Balancer
- Amazon RDS (MySQL)
- CloudWatch
- SNS

## Infrastructure as Code
Terraform

## Region
us-east-1