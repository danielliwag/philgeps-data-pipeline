terraform {
  required_providers {
    aws = {
      source  = "hashicorp/aws"
      version = "~> 5.0"
    }
    snowflake = {
      source  = "Snowflake-Labs/snowflake"
      version = "~> 0.76.0"
    }
  }
}

provider "aws" {
  region = var.region
}

# S3 bucket for raw data with prefix
resource "aws_s3_bucket" "raw_philgeps_data" {
  bucket = "raw-philgeps-data"
}

resource "aws_s3_bucket_ownership_controls" "raw_data" {
  bucket = aws_s3_bucket.raw_philgeps_data.id
  rule {
    object_ownership = "BucketOwnerEnforced"
  }
}

resource "aws_s3_bucket_versioning" "raw_data" {
  bucket = aws_s3_bucket.raw_philgeps_data.id
  versioning_configuration {
    status = "Enabled"
  }
}

resource "aws_s3_bucket_server_side_encryption_configuration" "raw_data" {
  bucket = aws_s3_bucket.raw_philgeps_data.id
  rule {
    apply_server_side_encryption_by_default {
      sse_algorithm = "AES256"
    }
  }
}

# IAM Instance Profile for EC2 to access S3 and SSM
resource "aws_iam_role" "ec2_s3_ssm" {
  name = "ec2-s3-ssm-role"

  assume_role_policy = jsonencode({
    Version = "2012-10-17"
    Statement = [{
      Effect = "Allow"
      Principal = {
        Service = "ec2.amazonaws.com"
      }
      Action = "sts:AssumeRole"
    }]
  })
}

resource "aws_iam_policy_attachment" "ec2_s3_ssm_attachment" {
  name       = "ec2-s3-ssm-attach"
  roles      = [aws_iam_role.ec2_s3_ssm.name]
  policy_arn = "arn:aws:iam::aws:policy/AmazonS3FullAccess"
}

resource "aws_iam_policy_attachment" "ec2_ssm_attachment" {
  name       = "ec2-ssm-attach"
  roles      = [aws_iam_role.ec2_s3_ssm.name]
  policy_arn = "arn:aws:iam::aws:policy/AmazonSSMFullAccess"
}

resource "aws_iam_instance_profile" "ec2_instance_profile" {
  name = "ec2-s3-ssm-profile"
  role = aws_iam_role.ec2_s3_ssm.name
}

# Snowflake provider for staging data warehouse
provider "snowflake" {
  account   = var.snowflake_account
  username  = var.snowflake_username
  password  = var.snowflake_password
  role      = var.snowflake_role
  warehouse = var.snowflake_warehouse
}

# Snowflake storage integration to access S3 bucket
resource "snowflake_storage_integration" "s3_integration" {
  name              = "S3_RAW_DATA_INTEGRATION"
  type              = "EXTERNAL_STAGE"
  storage_provider = "S3"
  enabled          = true
  storage_aws_role_arn = aws_iam_role.snowflake_access.arn
  storage_allowed_locations = [
    "s3://raw-philgeps-data/",
  ]
}

# IAM Role for Snowflake to access S3
resource "aws_iam_role" "snowflake_access" {
  name = "snowflake-s3-access-role"

  assume_role_policy = jsonencode({
    Version = "2012-10-17"
    Statement = [{
      Effect = "Allow"
      Principal = {
        AWS = "arn:aws:iam::${data.aws_caller_identity.current.account_id}:root"
      }
      Action = "sts:AssumeRole"
    }]
  })
}
resource "aws_iam_role_policy" "snowflake_s3_access" {
  name = "snowflake-s3-read-policy"
  role = aws_iam_role.snowflake_access.id

  policy = jsonencode({
    Version = "2012-10-17"
    Statement = [{
      Effect = "Allow"
      Action = [
        "s3:GetObject",
        "s3:GetObjectVersion",
        "s3:ListBucket"
      ]
      Resource = [
        aws_s3_bucket.raw_philgeps_data.arn,
        "${aws_s3_bucket.raw_philgeps_data.arn}/*"
      ]
    }]
  })
}

# External stage in Snowflake pointing to S3 raw bucket
resource "snowflake_stage" "raw_data_stage" {
  name                = "RAW_DATA_STAGE"
  url                 = "s3://raw-philgeps-data/"
  database            = var.snowflake_database
  schema              = var.snowflake_schema
  storage_integration = snowflake_storage_integration.s3_integration.name
  directory   = "ENABLE = true"
}

# Data provider to query caller identity for IAM
data "aws_caller_identity" "current" {}
