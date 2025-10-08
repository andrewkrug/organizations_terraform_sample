terraform {
  required_version = ">= 1.0"

  required_providers {
    aws = {
      source  = "hashicorp/aws"
      version = "~> 5.0"
    }
  }
}

provider "aws" {
  region = var.aws_region
}

# Get current AWS account ID
data "aws_caller_identity" "current" {}

# Get the organization
data "aws_organizations_organization" "org" {}

# Create Organizational Units
resource "aws_organizations_organizational_unit" "ous" {
  for_each = var.organizational_units

  name      = each.value.name
  parent_id = each.value.parent_id != "" ? each.value.parent_id : data.aws_organizations_organization.org.roots[0].id
}

# Create Service Control Policies
resource "aws_organizations_policy" "scps" {
  for_each = var.service_control_policies

  name        = each.value.name
  description = each.value.description
  content     = jsonencode(each.value.policy)
  type        = "SERVICE_CONTROL_POLICY"
}

# Attach SCPs to OUs
resource "aws_organizations_policy_attachment" "ou_attachments" {
  for_each = var.scp_ou_attachments

  policy_id = aws_organizations_policy.scps[each.value.policy_key].id
  target_id = aws_organizations_organizational_unit.ous[each.value.ou_key].id
}

# Attach SCPs to accounts
resource "aws_organizations_policy_attachment" "account_attachments" {
  for_each = var.scp_account_attachments

  policy_id = aws_organizations_policy.scps[each.value.policy_key].id
  target_id = each.value.account_id
}

# Move accounts to OUs (if specified)
resource "aws_organizations_account" "moved_accounts" {
  for_each = var.account_assignments

  name              = each.value.name
  email             = each.value.email
  parent_id         = aws_organizations_organizational_unit.ous[each.value.ou_key].id

  # These are only used for NEW account creation
  # For existing accounts, only parent_id (OU placement) matters
  role_name         = each.value.role_name
  iam_user_access_to_billing = each.value.iam_user_access_to_billing

  lifecycle {
    # Prevent recreation if account already exists
    ignore_changes = [role_name, iam_user_access_to_billing]
  }
}
