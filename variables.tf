variable "aws_region" { default = "us-east-1" }
variable "aws_profile" { default = "my-profile" }
variable "vpc_cidr" { default = "10.0.0.0/16" }
variable "public_subnet_cidrs" { default = ["10.0.1.0/24", "10.0.2.0/24", "10.0.3.0/24"] }
variable "private_subnet_cidrs" { default = ["10.0.4.0/24", "10.0.5.0/24", "10.0.6.0/24"] }
variable "availability_zones" { default = ["us-east-1a", "us-east-1b", "us-east-1c"] }
variable "tags" { default = { Name = "main-vpc", Environment = "Development", Owner = "Team Dev" } }
variable "vpc_name" { type = string }
variable "app_port" { default = 8080 }
variable "custom_ami_id" { type = string }
variable "db_password" {
  type = string
}
variable "db_username" {
  type = string
}

variable "domain_name" {
  type = string
}

variable "aws_keyname" {
  type = string
}
variable "high_threshold" {
  type = string
}
variable "low_threshold" {
  type = string
}
variable "cert_arn" { type = string }
variable "existing_ec2_kms_key_arn" { type = string }
variable "existing_rds_kms_key_arn" { type = string }
variable "existing_s3_kms_key_arn" { type = string }
variable "existing_secrets_kms_key_arn" { type = string }

