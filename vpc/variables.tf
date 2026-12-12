variable "vpc_cidr" {
  description = "CIDR block for the project VPC"
  type        = string
  default     = "10.20.0.0/23"
}

variable "project_name" {
  description = "Project name"
  type        = string
  default     = "scalable-web-app"
}

variable "availability_zones" {
  description = "Availability Zones"
  type        = list(string)
  default     = ["us-east-1a", "us-east-1b"]
}
# -------------------------
# EC2 Configuration
# -------------------------

variable "instance_type" {
  description = "EC2 instance type"
  type        = string
  default     = "t3.micro"
}
# -------------------------
# Auto Scaling Configuration
# -------------------------

variable "min_size" {
  description = "Minimum number of EC2 instances"
  type        = number
  default     = 2
}

variable "max_size" {
  description = "Maximum number of EC2 instances"
  type        = number
  default     = 4
}

variable "desired_capacity" {
  description = "Desired number of EC2 instances"
  type        = number
  default     = 2
}
variable "db_password" {
  description = "Password for the RDS database"
  type        = string
  sensitive   = true
}
variable "notification_email" {
  description = "Email address for project alerts"
  type        = string
}