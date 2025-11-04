# tf-aws-infra
# Terraform AWS Infrastructure Setup

This repository contains Terraform configuration files to set up a VPC, subnets, internet gateway, and route tables in AWS.

## Prerequisites
- AWS CLI configured with valid credentials.
- Terraform installed.

## Usage
1. Clone this repository.
2. Initialize Terraform:
   ```bash
   terraform init
   
   terraform plan -var="db_password=${DB_PASSWORD}" -var="custom_ami_id=${CUSTOM_AMI_ID}" -var="vpc_name=main"
   terraform apply -var="db_password=${DB_PASSWORD}" -var="custom_ami_id=${CUSTOM_AMI_ID}" -var="vpc_name=main"