provider "aws" {
  region  = var.aws_region
  profile = var.aws_profile
}

data "aws_availability_zones" "available" {}
data "aws_caller_identity" "current" {}

locals {
  az_names = slice(data.aws_availability_zones.available.names, 0, 3)
}

resource "random_uuid" "bucket_uuid" {}
resource "random_password" "db_password" {
  length           = 16
  special          = true
  override_special = "!#$%&*()-_=+[]{}<>:?"
}

# KMS Keys
data "aws_kms_key" "ec2_key" {
  count  = var.existing_ec2_kms_key_arn != "" ? 1 : 0
  key_id = var.existing_ec2_kms_key_arn
}

resource "aws_kms_key" "ec2_key" {
  count                   = var.existing_ec2_kms_key_arn == "" ? 1 : 0
  description             = "EC2 encryption key"
  enable_key_rotation     = true
  rotation_period_in_days = 90
  deletion_window_in_days = 30
  policy = jsonencode({
    Version = "2012-10-17"
    Statement = [
      {
        Sid       = "EnableRootAccess"
        Effect    = "Allow"
        Principal = { AWS = "arn:aws:iam::${data.aws_caller_identity.current.account_id}:root" }
        Action    = "kms:*"
        Resource  = "*"
      },
      {
        Sid       = "Allow use of the key"
        Effect    = "Allow"
        Principal = { AWS = "arn:aws:iam::${data.aws_caller_identity.current.account_id}:role/aws-service-role/autoscaling.amazonaws.com/AWSServiceRoleForAutoScaling" }
        Action = [
          "kms:Encrypt",
          "kms:Decrypt",
          "kms:ReEncrypt*",
          "kms:GenerateDataKey*",
          "kms:DescribeKey"
        ]
        Resource = "*"
      },
      {
        Sid       = "Allow attachment of persistent resources"
        Effect    = "Allow"
        Principal = { AWS = "arn:aws:iam::${data.aws_caller_identity.current.account_id}:role/aws-service-role/autoscaling.amazonaws.com/AWSServiceRoleForAutoScaling" }
        Action = [
          "kms:CreateGrant",
          "kms:ListGrants",
          "kms:RevokeGrant"
        ]
        Resource = "*"
        Condition = {
          Bool = { "kms:GrantIsForAWSResource" = "true" }
        }
      }
    ]
  })
  lifecycle {
    prevent_destroy = false
  }
}

resource "aws_kms_alias" "ec2_alias" {
  count         = var.existing_ec2_kms_key_arn == "" ? 1 : 0
  name          = "alias/ec2-key"
  target_key_id = aws_kms_key.ec2_key[0].key_id
}

data "aws_kms_key" "rds_key" {
  count  = var.existing_rds_kms_key_arn != "" ? 1 : 0
  key_id = var.existing_rds_kms_key_arn
}

resource "aws_kms_key" "rds_key" {
  count                   = var.existing_rds_kms_key_arn == "" ? 1 : 0
  description             = "KMS key for RDS"
  enable_key_rotation     = true
  rotation_period_in_days = 90
  deletion_window_in_days = 30
  policy = jsonencode({
    Version = "2012-10-17"
    Statement = [
      {
        Sid       = "Enable IAM User Permissions"
        Effect    = "Allow"
        Principal = { AWS = "arn:aws:iam::${data.aws_caller_identity.current.account_id}:root" }
        Action    = "kms:*"
        Resource  = "*"
      },
      {
        Sid       = "Allow RDS Use"
        Effect    = "Allow"
        Principal = { AWS = "arn:aws:iam::${data.aws_caller_identity.current.account_id}:role/aws-service-role/rds.amazonaws.com/AWSServiceRoleForRDS" }
        Action    = ["kms:CreateGrant", "kms:Decrypt", "kms:DescribeKey", "kms:Encrypt", "kms:GenerateDataKey*"]
        Resource  = "*"
      }
    ]
  })
  lifecycle {
    prevent_destroy = false
  }
}

resource "aws_kms_alias" "rds_alias" {
  count         = var.existing_rds_kms_key_arn == "" ? 1 : 0
  name          = "alias/rds-key"
  target_key_id = aws_kms_key.rds_key[0].key_id
}

data "aws_kms_key" "s3_key" {
  count  = var.existing_s3_kms_key_arn != "" ? 1 : 0
  key_id = var.existing_s3_kms_key_arn
}

resource "aws_kms_key" "s3_key" {
  count                   = var.existing_s3_kms_key_arn == "" ? 1 : 0
  description             = "KMS key for S3"
  enable_key_rotation     = true
  rotation_period_in_days = 90
  deletion_window_in_days = 30
  policy = jsonencode({
    Version = "2012-10-17"
    Statement = [
      {
        Sid       = "Enable IAM User Permissions"
        Effect    = "Allow"
        Principal = { AWS = "arn:aws:iam::${data.aws_caller_identity.current.account_id}:root" }
        Action    = "kms:*"
        Resource  = "*"
      },
      {
        Sid       = "Allow S3 Use"
        Effect    = "Allow"
        Principal = { AWS = "arn:aws:iam::${data.aws_caller_identity.current.account_id}:role/EC2_Combined_Role" }
        Action    = ["kms:Decrypt", "kms:Encrypt", "kms:GenerateDataKey"]
        Resource  = "*"
      }
    ]
  })
  lifecycle {
    prevent_destroy = false
  }
}

resource "aws_kms_alias" "s3_alias" {
  count         = var.existing_s3_kms_key_arn == "" ? 1 : 0
  name          = "alias/s3-key"
  target_key_id = aws_kms_key.s3_key[0].key_id
}

data "aws_kms_key" "secrets_key" {
  count  = var.existing_secrets_kms_key_arn != "" ? 1 : 0
  key_id = var.existing_secrets_kms_key_arn
}

resource "aws_kms_key" "secrets_key" {
  count                   = var.existing_secrets_kms_key_arn == "" ? 1 : 0
  description             = "KMS key for Secrets Manager"
  enable_key_rotation     = true
  rotation_period_in_days = 90
  deletion_window_in_days = 30
  policy = jsonencode({
    Version = "2012-10-17"
    Statement = [
      {
        Sid       = "Enable IAM User Permissions"
        Effect    = "Allow"
        Principal = { AWS = "arn:aws:iam::${data.aws_caller_identity.current.account_id}:root" }
        Action    = "kms:*"
        Resource  = "*"
      },
      {
        Sid       = "Allow EC2 Use"
        Effect    = "Allow"
        Principal = { AWS = "arn:aws:iam::${data.aws_caller_identity.current.account_id}:role/EC2_Combined_Role" }
        Action    = ["kms:Decrypt", "kms:Encrypt", "kms:GenerateDataKey"]
        Resource  = "*"
      }
    ]
  })
  lifecycle {
    prevent_destroy = false
  }
}

resource "aws_kms_alias" "secrets_alias" {
  count         = var.existing_secrets_kms_key_arn == "" ? 1 : 0
  name          = "alias/secrets_manager-key"
  target_key_id = aws_kms_key.secrets_key[0].key_id
}

locals {
  ec2_kms_key_arn     = var.existing_ec2_kms_key_arn != "" ? data.aws_kms_key.ec2_key[0].arn : aws_kms_key.ec2_key[0].arn
  rds_kms_key_arn     = var.existing_rds_kms_key_arn != "" ? data.aws_kms_key.rds_key[0].arn : aws_kms_key.rds_key[0].arn
  s3_kms_key_arn      = var.existing_s3_kms_key_arn != "" ? data.aws_kms_key.s3_key[0].arn : aws_kms_key.s3_key[0].arn
  secrets_kms_key_arn = var.existing_secrets_kms_key_arn != "" ? data.aws_kms_key.secrets_key[0].arn : aws_kms_key.secrets_key[0].arn
}

# VPC Setup
resource "aws_vpc" "main_vpc" {
  cidr_block           = var.vpc_cidr
  enable_dns_support   = true
  enable_dns_hostnames = true
  tags                 = { Name = "${var.vpc_name}-VPC" }
}

resource "aws_internet_gateway" "igw" {
  vpc_id = aws_vpc.main_vpc.id
  tags   = { Name = "${var.vpc_name}-IGW" }
}

resource "aws_subnet" "public" {
  count                   = min(length(var.public_subnet_cidrs), length(local.az_names))
  vpc_id                  = aws_vpc.main_vpc.id
  cidr_block              = var.public_subnet_cidrs[count.index]
  availability_zone       = local.az_names[count.index]
  map_public_ip_on_launch = true
  tags                    = { Name = "${var.vpc_name}-Public-Subnet-${count.index + 1}" }
}

resource "aws_subnet" "private" {
  count             = min(length(var.private_subnet_cidrs), length(local.az_names))
  vpc_id            = aws_vpc.main_vpc.id
  cidr_block        = var.private_subnet_cidrs[count.index]
  availability_zone = local.az_names[count.index]
  tags              = { Name = "${var.vpc_name}-Private-Subnet-${count.index + 1}" }
}

resource "aws_route_table" "public" {
  vpc_id = aws_vpc.main_vpc.id
  tags   = { Name = "${var.vpc_name}-Public-RT" }
}

resource "aws_route" "public_route" {
  route_table_id         = aws_route_table.public.id
  destination_cidr_block = "0.0.0.0/0"
  gateway_id             = aws_internet_gateway.igw.id
}

resource "aws_route_table_association" "public_association" {
  count          = length(aws_subnet.public)
  subnet_id      = aws_subnet.public[count.index].id
  route_table_id = aws_route_table.public.id
}

resource "aws_route_table" "private" {
  vpc_id = aws_vpc.main_vpc.id
  tags   = { Name = "${var.vpc_name}-Private-RT" }
}

resource "aws_route_table_association" "private_association" {
  count          = length(aws_subnet.private)
  subnet_id      = aws_subnet.private[count.index].id
  route_table_id = aws_route_table.private.id
}

# S3 Bucket
resource "aws_s3_bucket" "app_bucket" {
  bucket        = "csye6225-${random_uuid.bucket_uuid.result}"
  force_destroy = true
  tags          = { Name = "${var.vpc_name}-S3-Bucket" }
}

resource "aws_s3_bucket_server_side_encryption_configuration" "app_bucket_encryption" {
  bucket = aws_s3_bucket.app_bucket.bucket
  rule {
    apply_server_side_encryption_by_default {
      sse_algorithm     = "aws:kms"
      kms_master_key_id = local.s3_kms_key_arn
    }
  }
}

resource "aws_s3_bucket_lifecycle_configuration" "app_bucket_lifecycle" {
  bucket = aws_s3_bucket.app_bucket.bucket
  rule {
    id     = "transition-to-ia"
    status = "Enabled"
    filter { prefix = "" }
    transition {
      days          = 30
      storage_class = "STANDARD_IA"
    }
  }
}

# Secrets Manager for DB Password
resource "aws_secretsmanager_secret" "db_password" {
  name                    = "csye6225-db-password"
  kms_key_id              = local.secrets_kms_key_arn
  recovery_window_in_days = 0
}

resource "aws_secretsmanager_secret_version" "db_password_version" {
  secret_id     = aws_secretsmanager_secret.db_password.id
  secret_string = random_password.db_password.result
}

# Load Balancer Security Group
resource "aws_security_group" "lb_sg" {
  vpc_id = aws_vpc.main_vpc.id
  # ingress {
  #   from_port   = 80
  #   to_port     = 80
  #   protocol    = "tcp"
  #   cidr_blocks = ["0.0.0.0/0"]
  # }
  ingress {
    from_port   = 443
    to_port     = 443
    protocol    = "tcp"
    cidr_blocks = ["0.0.0.0/0"]
  }
  egress {
    from_port   = 0
    to_port     = 0
    protocol    = "-1"
    cidr_blocks = ["0.0.0.0/0"]
  }
  tags = { Name = "${var.vpc_name}-LB-SG" }
}

# Application Security Group
resource "aws_security_group" "app_sg" {
  vpc_id = aws_vpc.main_vpc.id
  ingress {
    from_port       = var.app_port
    to_port         = var.app_port
    protocol        = "tcp"
    security_groups = [aws_security_group.lb_sg.id]
    description     = "Allow traffic from ALB"
  }
  ingress {
    from_port   = 22
    to_port     = 22
    protocol    = "tcp"
    cidr_blocks = ["0.0.0.0/0"]
    description = "Allow SSH access for debugging"
  }
  egress {
    from_port   = 0
    to_port     = 0
    protocol    = "-1"
    cidr_blocks = ["0.0.0.0/0"]
    description = "Allow all outbound traffic"
  }
  tags = { Name = "${var.vpc_name}-App-SG" }
}

# Database Security Group
resource "aws_security_group" "db_sg" {
  vpc_id = aws_vpc.main_vpc.id
  ingress {
    from_port       = 5432
    to_port         = 5432
    protocol        = "tcp"
    security_groups = [aws_security_group.app_sg.id]
  }
  egress {
    from_port   = 0
    to_port     = 0
    protocol    = "-1"
    cidr_blocks = ["0.0.0.0/0"]
  }
  tags = { Name = "${var.vpc_name}-DB-SG" }
}

# RDS Setup
resource "aws_db_parameter_group" "postgres_pg" {
  name   = "csye6225-pg"
  family = "postgres17"
  tags   = { Name = "${var.vpc_name}-Postgres-PG" }
}

resource "aws_db_subnet_group" "rds_subnet_group" {
  name       = "csye6225-subnet-group"
  subnet_ids = aws_subnet.private[*].id
  tags       = { Name = "${var.vpc_name}-RDS-Subnet-Group" }
}

resource "aws_db_instance" "rds_instance" {
  identifier             = "csye6225"
  engine                 = "postgres"
  engine_version         = "17.2"
  instance_class         = "db.t3.micro"
  allocated_storage      = 20
  username               = var.db_username
  password               = random_password.db_password.result
  db_name                = "csye6225"
  multi_az               = false
  publicly_accessible    = false
  vpc_security_group_ids = [aws_security_group.db_sg.id]
  db_subnet_group_name   = aws_db_subnet_group.rds_subnet_group.name
  parameter_group_name   = aws_db_parameter_group.postgres_pg.name
  skip_final_snapshot    = true
  storage_encrypted      = true
  kms_key_id             = local.rds_kms_key_arn
  tags                   = { Name = "${var.vpc_name}-RDS" }
}

# IAM Role for EC2
resource "aws_iam_role" "ec2_combined_role" {
  name = "EC2_Combined_Role"
  assume_role_policy = jsonencode({
    Version = "2012-10-17"
    Statement = [{
      Action    = "sts:AssumeRole"
      Effect    = "Allow"
      Principal = { Service = "ec2.amazonaws.com" }
    }]
  })
  tags = { Name = "${var.vpc_name}-EC2-Combined-Role" }
}

resource "aws_iam_role_policy" "ec2_s3_policy" {
  name = "EC2_S3_Policy"
  role = aws_iam_role.ec2_combined_role.id
  policy = jsonencode({
    Version = "2012-10-17"
    Statement = [{
      Effect   = "Allow"
      Action   = ["s3:PutObject", "s3:GetObject", "s3:DeleteObject", "s3:ListBucket"]
      Resource = [aws_s3_bucket.app_bucket.arn, "${aws_s3_bucket.app_bucket.arn}/*"]
    }]
  })
}

resource "aws_iam_role_policy" "ec2_cloudwatch_policy" {
  name = "EC2_CloudWatch_Policy"
  role = aws_iam_role.ec2_combined_role.id
  policy = jsonencode({
    Version = "2012-10-17"
    Statement = [
      {
        Effect = "Allow"
        Action = [
          "cloudwatch:PutMetricData",
          "logs:CreateLogGroup",
          "logs:CreateLogStream",
          "logs:PutLogEvents"
        ]
        Resource = ["*"]
      }
    ]
  })
}

resource "aws_iam_role_policy" "ec2_secrets_policy" {
  name = "EC2_Secrets_Policy"
  role = aws_iam_role.ec2_combined_role.id
  policy = jsonencode({
    Version = "2012-10-17"
    Statement = [{
      Effect   = "Allow"
      Action   = ["secretsmanager:GetSecretValue"]
      Resource = [aws_secretsmanager_secret.db_password.arn]
    }]
  })
}

resource "aws_iam_role_policy" "ec2_kms_policy" {
  name = "EC2_KMS_Policy"
  role = aws_iam_role.ec2_combined_role.id
  policy = jsonencode({
    Version = "2012-10-17"
    Statement = [{
      Effect = "Allow"
      Action = [
        "kms:Decrypt",
        "kms:Encrypt",
        "kms:GenerateDataKey",
        "kms:CreateGrant",
        "kms:DescribeKey",
        "kms:ReEncrypt*",
        "kms:GenerateDataKeyWithoutPlaintext"
      ]
      Resource = [
        local.ec2_kms_key_arn,
        local.rds_kms_key_arn,
        local.s3_kms_key_arn,
        local.secrets_kms_key_arn
      ]
    }]
  })
}

resource "aws_iam_instance_profile" "ec2_combined_profile" {
  name = "EC2_Combined_Profile"
  role = aws_iam_role.ec2_combined_role.name
}

# Launch Template
resource "aws_launch_template" "webapp_lt" {
  name_prefix   = "csye6225_lt"
  image_id      = var.custom_ami_id
  instance_type = "t2.micro"
  key_name      = var.aws_keyname
  user_data = base64encode(<<-EOF
#!/bin/bash
set -e
  sudo mkdir -p /var/log/tomcat9
  sudo chown csye6225user:csye6225 /var/log/tomcat9
  sudo chmod 755 /var/log/tomcat9

# Update package lists and install dependencies silently
for i in {1..3}; do
  if sudo apt-get update -y && sudo apt-get install -y unzip curl netcat-traditional; then
    break
  else
    sleep 10
  fi
  if [ "$i" -eq 3 ]; then
    exit 1
  fi
done

# Install AWS CLI silently
mkdir -p /tmp/awscli
cd /tmp/awscli
for i in {1..3}; do
  if curl -s "https://awscli.amazonaws.com/awscli-exe-linux-x86_64.zip" -o "awscliv2.zip"; then
    break
  else
    sleep 10
  fi
  if [ "$i" -eq 3 ]; then
    if command -v aws &>/dev/null; then
      break
    else
      exit 1
    fi
  fi
done

if [ -f "awscliv2.zip" ]; then
  unzip -q awscliv2.zip
  sudo ./aws/install --update
fi
cd /
rm -rf /tmp/awscli

# Verify AWS CLI silently
if ! command -v aws &>/dev/null; then
  exit 1
fi

# Prepare .env directory
sudo mkdir -p /opt/csye6225/webapp
ENV_FILE="/opt/csye6225/webapp/.env"

# Remove existing .env file
if [ -f "$ENV_FILE" ]; then
  sudo rm -f "$ENV_FILE" || exit 1
fi

# Verify directory writable
sudo touch "$ENV_FILE.test" || exit 1
sudo rm -f "$ENV_FILE.test"

# Retrieve DB password
for i in {1..5}; do
  DB_PASSWORD=$(aws secretsmanager get-secret-value --secret-id "${aws_secretsmanager_secret.db_password.name}" --region "${var.aws_region}" --query SecretString --output text)
  if [ -n "$DB_PASSWORD" ]; then
    break
  else
    sleep 10
  fi
  if [ "$i" -eq 5 ]; then
    exit 1
  fi
done

# Create new .env file
{
  echo "DB_URL=jdbc:postgresql://${aws_db_instance.rds_instance.endpoint}/csye6225"
  echo "DB_USERNAME=${var.db_username}"
  echo "DB_PASSWORD=$DB_PASSWORD"
  echo "DB_HOST=$(echo "${aws_db_instance.rds_instance.endpoint}" | cut -d':' -f1)"
  echo "DB_PORT=5432"
  echo "S3_BUCKET=${aws_s3_bucket.app_bucket.bucket}"
  echo "AWS_REGION=${var.aws_region}"
  echo "PORT=8080"
} > "$ENV_FILE" || exit 1

# Set permissions
sudo chown csye6225user:csye6225 "$ENV_FILE" || exit 1
sudo chmod 600 "$ENV_FILE" || exit 1

# Wait for RDS
DB_HOST=$(echo "${aws_db_instance.rds_instance.endpoint}" | cut -d':' -f1)
for i in {1..30}; do
  if nc -zv "$DB_HOST" 5432 2>/dev/null; then
    break
  else
    sleep 10
  fi
  if [ "$i" -eq 30 ]; then
    exit 1
  fi
done

if [ ! -f "/opt/aws/amazon-cloudwatch-agent/bin/amazon-cloudwatch-agent-ctl" ]; then
  curl -s "https://s3.amazonaws.com/amazoncloudwatch-agent/ubuntu/amd64/latest/amazon-cloudwatch-agent.deb" -o /tmp/amazon-cloudwatch-agent.deb
  sudo dpkg -i /tmp/amazon-cloudwatch-agent.deb
  rm -f /tmp/amazon-cloudwatch-agent.deb
fi

  sudo /opt/aws/amazon-cloudwatch-agent/bin/amazon-cloudwatch-agent-ctl -a fetch-config -m ec2 -s -c file:/opt/aws/amazon-cloudwatch-agent/etc/amazon-cloudwatch-agent.json
  sudo systemctl restart amazon-cloudwatch-agent
  sudo systemctl restart myservice.service

EOF
  )
  network_interfaces {
    associate_public_ip_address = true
    security_groups             = [aws_security_group.app_sg.id]
  }
  iam_instance_profile {
    name = aws_iam_instance_profile.ec2_combined_profile.name
  }
  tag_specifications {
    resource_type = "instance"
    tags          = { Name = "${var.vpc_name}-WebApp" }
  }
  block_device_mappings {
    device_name = "/dev/sda1"
    ebs {
      volume_size           = 25
      volume_type           = "gp2"
      delete_on_termination = true
      encrypted             = true
      kms_key_id            = local.ec2_kms_key_arn
    }
  }
  depends_on = [time_sleep.kms_propagation]
}

# Auto Scaling Group
resource "aws_autoscaling_group" "webapp_asg" {
  name                = "csye6225_asg"
  vpc_zone_identifier = aws_subnet.public[*].id
  instance_refresh {
    strategy = "Rolling"
    preferences {
      min_healthy_percentage = 90
      instance_warmup        = 180
    }
  }
  launch_template {
    id      = aws_launch_template.webapp_lt.id
    version = "$Latest"
  }
  min_size                  = 3
  max_size                  = 5
  desired_capacity          = 3
  target_group_arns         = [aws_lb_target_group.webapp_tg.arn]
  health_check_type         = "ELB"
  termination_policies      = ["OldestInstance"]
  health_check_grace_period = 300
  tag {
    key                 = "Name"
    value               = "${var.vpc_name}-ASG-Instance"
    propagate_at_launch = true
  }
  depends_on = [
    aws_db_instance.rds_instance,
    aws_secretsmanager_secret_version.db_password_version,
    aws_s3_bucket.app_bucket,
    aws_lb_target_group.webapp_tg,
    null_resource.kms_key_ready
  ]
}

# Auto Scaling Policies
resource "aws_autoscaling_policy" "scale_up" {
  name                   = "scale-up"
  scaling_adjustment     = 1
  adjustment_type        = "ChangeInCapacity"
  cooldown               = 60
  autoscaling_group_name = aws_autoscaling_group.webapp_asg.name
}

resource "aws_autoscaling_policy" "scale_down" {
  name                   = "scale-down"
  scaling_adjustment     = -1
  adjustment_type        = "ChangeInCapacity"
  cooldown               = 60
  autoscaling_group_name = aws_autoscaling_group.webapp_asg.name
}

resource "aws_cloudwatch_metric_alarm" "cpu_high" {
  alarm_name          = "cpu-usage-high"
  comparison_operator = "GreaterThanThreshold"
  evaluation_periods  = "1"
  metric_name         = "CPUUtilization"
  namespace           = "AWS/EC2"
  period              = "60"
  statistic           = "Average"
  threshold           = var.high_threshold
  alarm_description   = "Scale up if CPU > ${var.high_threshold}%"
  alarm_actions       = [aws_autoscaling_policy.scale_up.arn]
  dimensions = {
    AutoScalingGroupName = aws_autoscaling_group.webapp_asg.name
  }
}

resource "aws_cloudwatch_metric_alarm" "cpu_low" {
  alarm_name          = "cpu-usage-low"
  comparison_operator = "LessThanThreshold"
  evaluation_periods  = "1"
  metric_name         = "CPUUtilization"
  namespace           = "AWS/EC2"
  period              = "60"
  statistic           = "Average"
  threshold           = var.low_threshold
  alarm_description   = "Scale down if CPU < ${var.low_threshold}%"
  alarm_actions       = [aws_autoscaling_policy.scale_down.arn]
  dimensions = {
    AutoScalingGroupName = aws_autoscaling_group.webapp_asg.name
  }
}

# Application Load Balancer
resource "aws_lb" "webapp_lb" {
  name               = "csye6225-lb"
  internal           = false
  load_balancer_type = "application"
  security_groups    = [aws_security_group.lb_sg.id]
  subnets            = aws_subnet.public[*].id
  tags               = { Name = "${var.vpc_name}-ALB" }
}

resource "aws_lb_target_group" "webapp_tg" {
  name     = "csye6225-tg"
  port     = var.app_port
  protocol = "HTTP"
  vpc_id   = aws_vpc.main_vpc.id
  health_check {
    path                = "/healthz"
    protocol            = "HTTP"
    matcher             = "200"
    interval            = 60
    timeout             = 5
    healthy_threshold   = 2
    unhealthy_threshold = 2
  }
  tags = { Name = "${var.vpc_name}-TG" }
}

resource "aws_lb_listener" "http_listener" {
  load_balancer_arn = aws_lb.webapp_lb.arn
  port              = 80
  protocol          = "HTTP"
  default_action {
    type             = "forward"
    target_group_arn = aws_lb_target_group.webapp_tg.arn
  }
}

resource "aws_lb_listener" "https_listener" {
  load_balancer_arn = aws_lb.webapp_lb.arn
  port              = 443
  protocol          = "HTTPS"
  certificate_arn   = var.cert_arn
  default_action {
    type             = "forward"
    target_group_arn = aws_lb_target_group.webapp_tg.arn
  }
}

# Route 53 DNS
data "aws_route53_zone" "existing_zone" {
  name = "${var.aws_profile}.${var.domain_name}."
}

resource "aws_route53_record" "app_record" {
  zone_id = data.aws_route53_zone.existing_zone.zone_id
  name    = "${var.aws_profile}.${var.domain_name}"
  type    = "A"
  alias {
    name                   = aws_lb.webapp_lb.dns_name
    zone_id                = aws_lb.webapp_lb.zone_id
    evaluate_target_health = true
  }
}

resource "null_resource" "kms_key_ready" {
  count = var.existing_ec2_kms_key_arn == "" ? 1 : 0
  provisioner "local-exec" {
    command = <<-EOT
      #!/bin/bash
      set -e
      KEY_ARN="${aws_kms_key.ec2_key[0].arn}"
      echo "Checking KMS key: $KEY_ARN"
      until aws kms describe-key --key-id "$KEY_ARN" --region "${var.aws_region}" --profile "${var.aws_profile}" --query 'KeyMetadata.KeyState' --output text | grep -q "Enabled"; do
        echo "Waiting for KMS key to become enabled..."
        sleep 10
      done
      echo "KMS key is enabled"
    EOT
  }
  depends_on = [aws_kms_key.ec2_key]
}

# KMS Readiness
# resource "null_resource" "kms_key_ready" {
#   count = var.existing_ec2_kms_key_arn == "" ? 1 : 0 # Only run if creating a new key
#   provisioner "local-exec" {
#     command = <<-EOT
#       #!/bin/bash
#       set -e
#       echo "Checking KMS key: ${local.ec2_kms_key_arn}"
#       MAX_ATTEMPTS=30
#       ATTEMPT=1
#       until [ "$ATTEMPT" -gt "$MAX_ATTEMPTS" ]; do
#         STATE=$(aws kms describe-key --key-id "${local.ec2_kms_key_arn}" --region "${var.aws_region}" --query 'KeyMetadata.KeyState' --output text 2>&1)
#         if [ $? -eq 0 ] && [ "$STATE" = "Enabled" ]; then
#           echo "KMS key is enabled after $ATTEMPT attempts"
#           exit 0
#         fi
#         echo "Attempt $ATTEMPT/$MAX_ATTEMPTS: KMS key state is '$STATE' (waiting 10s)..."
#         sleep 10
#         ATTEMPT=$((ATTEMPT + 1))
#       done
#       echo "Error: KMS key not enabled after $MAX_ATTEMPTS attempts. Last state: '$STATE'"
#       exit 1
#     EOT
#   }
#   depends_on = [aws_kms_key.ec2_key]
# }

resource "time_sleep" "kms_propagation" {
  count           = var.existing_ec2_kms_key_arn == "" ? 1 : 0
  create_duration = "5m"
  depends_on      = [aws_kms_key.ec2_key]
}