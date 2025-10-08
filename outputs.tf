output "organization_id" {
  description = "The ID of the AWS Organization"
  value       = data.aws_organizations_organization.org.id
}

output "organization_arn" {
  description = "The ARN of the AWS Organization"
  value       = data.aws_organizations_organization.org.arn
}

output "root_id" {
  description = "The ID of the root organizational unit"
  value       = data.aws_organizations_organization.org.roots[0].id
}

output "organizational_units" {
  description = "Map of created Organizational Units"
  value = {
    for k, ou in aws_organizations_organizational_unit.ous : k => {
      id   = ou.id
      arn  = ou.arn
      name = ou.name
    }
  }
}

output "service_control_policies" {
  description = "Map of created Service Control Policies"
  value = {
    for k, scp in aws_organizations_policy.scps : k => {
      id          = scp.id
      arn         = scp.arn
      name        = scp.name
      description = scp.description
    }
  }
}

output "current_account_id" {
  description = "Current AWS Account ID"
  value       = data.aws_caller_identity.current.account_id
}
