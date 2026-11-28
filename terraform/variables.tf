variable "region" {
  description = "AWS region to deploy resources"
  type        = string
  default     = "ap-southeast-1"
}

variable "bucket_name" {
  description = "Name of the S3 bucket for philgeps data"
  type        = string
  default     = "philgeps-data"
}

# Snowflake variables for data warehouse integration
variable "snowflake_account" {
  description = "Snowflake account identifier"
  type        = string
}

variable "snowflake_username" {
  description = "Snowflake username"
  type        = string
}

variable "snowflake_password" {
  description = "Snowflake password"
  type        = string
  sensitive   = true
}

variable "snowflake_role" {
  description = "Snowflake role to use"
  type        = string
}

variable "snowflake_warehouse" {
  description = "Snowflake warehouse for staging"
  type        = string
}

variable "snowflake_database" {
  description = "Snowflake database for staging"
  type        = string
}

variable "snowflake_schema" {
  description = "Snowflake schema for staging"
  type        = string
}