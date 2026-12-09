variable "project" {
  description = "Name prefix for all resources."
  type        = string
  default     = "yuyake-app"
}

variable "aws_region" {
  description = "AWS region."
  type        = string
  default     = "ap-northeast-1"
}

variable "aws_profile" {
  description = "AWS CLI profile to use. Leave null to use AWS_PROFILE / the default credential chain."
  type        = string
  default     = null
}

variable "aws_account_id" {
  description = "The only AWS account this configuration may be applied to (12 digits)."
  type        = string

  validation {
    condition     = can(regex("^[0-9]{12}$", var.aws_account_id))
    error_message = "aws_account_id must be a 12-digit AWS account ID."
  }
}

variable "vpc_cidr" {
  description = "CIDR block of the dedicated VPC. Choose a range that does not overlap with any network you may peer with later."
  type        = string
  default     = "10.0.0.0/16"
}

variable "root_domain" {
  description = "DNS zone of the service, e.g. <service>.<company-domain>. With the default empty app_subdomain the app is served at this host name itself."
  type        = string

  validation {
    condition     = can(regex("^[a-z0-9]([a-z0-9-]*[a-z0-9])?(\\.[a-z0-9]([a-z0-9-]*[a-z0-9])?)+$", var.root_domain))
    error_message = "root_domain must be a lower-case domain name such as service.example.com."
  }
}

variable "app_subdomain" {
  description = "Optional subdomain of root_domain. Empty (default): the app is served at root_domain itself. The resulting host name is used as APP_HOST, the LINE endpoint URL and in the NFC tag / QR URLs."
  type        = string
  default     = ""
}

variable "create_hosted_zone" {
  description = "true: create the Route 53 hosted zone for root_domain here (then ask the owner of the parent domain to delegate it using the name_servers output). false: use a hosted zone that already exists in this account."
  type        = bool
  default     = false
}

variable "enable_app" {
  description = "Stage 2 switch. false: network, RDS, ECR, IAM, logs only. true: also ACM, ALB, ECS service, DNS and ALB alarms."
  type        = bool
  default     = false
}

variable "image_tag" {
  description = "Tag of the image in ECR to run (tags are immutable, use e.g. the git SHA). Required when enable_app = true."
  type        = string
  default     = ""
}

variable "task_cpu" {
  description = "Fargate task CPU units (512 = 0.5 vCPU)."
  type        = number
  default     = 512
}

variable "task_memory" {
  description = "Fargate task memory in MiB. Must be a valid combination with task_cpu."
  type        = number
  default     = 2048
}

variable "desired_count" {
  description = "Number of running tasks."
  type        = number
  default     = 1
}

variable "db_instance_class" {
  description = "RDS instance class."
  type        = string
  default     = "db.t4g.micro"
}

variable "db_allocated_storage" {
  description = "RDS storage in GiB (gp3)."
  type        = number
  default     = 20
}

variable "db_engine_version" {
  description = "PostgreSQL major version. Minor versions are upgraded automatically."
  type        = string
  default     = "16"
}

variable "db_backup_retention_days" {
  description = "Days to keep RDS automated backups."
  type        = number
  default     = 7
}

variable "db_connections_alarm_threshold" {
  description = "Alarm when RDS connections exceed this number (db.t4g.micro allows roughly 80-90)."
  type        = number
  default     = 60
}

variable "deletion_protection" {
  description = "Protect RDS and ALB from deletion. Set to false (and apply) before terraform destroy."
  type        = bool
  default     = true
}

variable "log_retention_days" {
  description = "CloudWatch Logs retention."
  type        = number
  default     = 30
}

variable "alert_email" {
  description = "Email address subscribed to alarm notifications. Empty to skip (alarms still exist, but nobody is notified)."
  type        = string
  default     = ""
}
