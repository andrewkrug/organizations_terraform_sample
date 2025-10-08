variable "aws_region" {
  description = "AWS region for the provider"
  type        = string
  default     = "us-east-1"
}

variable "organizational_units" {
  description = "Map of Organizational Units to create"
  type = map(object({
    name      = string
    parent_id = string # Empty string means root
  }))
  default = {}
}

variable "service_control_policies" {
  description = "Map of Service Control Policies to create"
  type = map(object({
    name        = string
    description = string
    policy      = any # IAM policy document as object
  }))
  default = {}
}

variable "scp_ou_attachments" {
  description = "Map of SCP to OU attachments"
  type = map(object({
    policy_key = string
    ou_key     = string
  }))
  default = {}
}

variable "scp_account_attachments" {
  description = "Map of SCP to account attachments"
  type = map(object({
    policy_key = string
    account_id = string
  }))
  default = {}
}

variable "account_assignments" {
  description = "Map of accounts to assign to OUs"
  type = map(object({
    name      = string
    email     = string
    ou_key    = string
    role_name = string
    iam_user_access_to_billing = string
  }))
  default = {}
}
