.PHONY: help init plan apply destroy test-case-1 test-case-2 test-case-3 clean validate fmt

# Default test case
TEST_CASE ?= 1

# Color output
BLUE := \033[0;34m
GREEN := \033[0;32m
YELLOW := \033[1;33m
RED := \033[0;31m
NC := \033[0m # No Color

help: ## Show this help message
	@echo "$(BLUE)AWS Organizations Terraform - Available Commands$(NC)"
	@echo ""
	@grep -E '^[a-zA-Z_-]+:.*?## .*$$' $(MAKEFILE_LIST) | sort | awk 'BEGIN {FS = ":.*?## "}; {printf "  $(GREEN)%-20s$(NC) %s\n", $$1, $$2}'
	@echo ""
	@echo "$(YELLOW)Test Cases:$(NC)"
	@echo "  make test-case-1    # Deny large EC2 instances"
	@echo "  make test-case-2    # Deny non-approved regions"
	@echo "  make test-case-3    # Protect security services"

init: ## Initialize Terraform
	@echo "$(BLUE)Initializing Terraform...$(NC)"
	@terraform init

validate: init ## Validate Terraform configuration
	@echo "$(BLUE)Validating Terraform configuration...$(NC)"
	@terraform validate

fmt: ## Format Terraform files
	@echo "$(BLUE)Formatting Terraform files...$(NC)"
	@terraform fmt -recursive

plan: init ## Run terraform plan (requires TEST_CASE variable)
	@echo "$(BLUE)Running Terraform plan for test case $(TEST_CASE)...$(NC)"
	@if [ ! -f "test-cases/test-case-$(TEST_CASE).tfvars" ]; then \
		echo "$(RED)Error: test-cases/test-case-$(TEST_CASE).tfvars not found$(NC)"; \
		exit 1; \
	fi
	@terraform plan -var-file=test-cases/test-case-$(TEST_CASE).tfvars

apply: init ## Apply terraform configuration (requires TEST_CASE variable)
	@echo "$(YELLOW)WARNING: This will create AWS resources!$(NC)"
	@echo "$(BLUE)Applying test case $(TEST_CASE)...$(NC)"
	@if [ ! -f "test-cases/test-case-$(TEST_CASE).tfvars" ]; then \
		echo "$(RED)Error: test-cases/test-case-$(TEST_CASE).tfvars not found$(NC)"; \
		exit 1; \
	fi
	@terraform apply -var-file=test-cases/test-case-$(TEST_CASE).tfvars -auto-approve

destroy: ## Destroy terraform resources
	@echo "$(RED)Destroying Terraform resources...$(NC)"
	@if [ -f "test-cases/test-case-$(TEST_CASE).tfvars" ]; then \
		terraform destroy -var-file=test-cases/test-case-$(TEST_CASE).tfvars -auto-approve; \
	else \
		terraform destroy -auto-approve; \
	fi

test-case-1: ## Run test case 1: Deny large EC2 instances
	@echo "$(GREEN)╔═══════════════════════════════════════════════════════════╗$(NC)"
	@echo "$(GREEN)║  TEST CASE 1: Deny Large EC2 Instances                   ║$(NC)"
	@echo "$(GREEN)╚═══════════════════════════════════════════════════════════╝$(NC)"
	@echo ""
	@echo "$(BLUE)This test will:$(NC)"
	@echo "  1. Create a 'Development' OU"
	@echo "  2. Apply an SCP that denies launching large instance types"
	@echo "  3. Attach the SCP to the Development OU"
	@echo ""
	@$(MAKE) apply TEST_CASE=1
	@echo ""
	@echo "$(GREEN)✓ Test Case 1 Applied!$(NC)"
	@echo ""
	@echo "$(YELLOW)Next Steps - Test the SCP:$(NC)"
	@echo "  1. If testing with current account, uncomment scp_account_attachments in test-case-1.tfvars"
	@echo "  2. Try to launch a denied instance type:"
	@echo "     $(BLUE)aws ec2 run-instances --instance-type c5.large --image-id ami-0c55b159cbfafe1f0 --count 1$(NC)"
	@echo "  3. You should receive an access denied error"
	@echo ""
	@echo "$(YELLOW)View the denial in CloudTrail Lake:$(NC)"
	@echo "  Run this query in CloudTrail Lake:"
	@echo "  $(BLUE)SELECT eventTime, eventName, errorCode, errorMessage$(NC)"
	@echo "  $(BLUE)FROM <event-data-store-id>$(NC)"
	@echo "  $(BLUE)WHERE eventName = 'RunInstances' AND errorCode = 'Client.UnauthorizedOperation'$(NC)"
	@echo "  $(BLUE)ORDER BY eventTime DESC$(NC)"

test-case-2: ## Run test case 2: Deny non-approved regions
	@echo "$(GREEN)╔═══════════════════════════════════════════════════════════╗$(NC)"
	@echo "$(GREEN)║  TEST CASE 2: Deny Non-Approved Regions                  ║$(NC)"
	@echo "$(GREEN)╚═══════════════════════════════════════════════════════════╝$(NC)"
	@echo ""
	@echo "$(BLUE)This test will:$(NC)"
	@echo "  1. Create a 'Production' OU"
	@echo "  2. Apply an SCP that restricts operations to us-east-1 and us-west-2"
	@echo "  3. Attach the SCP to the Production OU"
	@echo ""
	@$(MAKE) apply TEST_CASE=2
	@echo ""
	@echo "$(GREEN)✓ Test Case 2 Applied!$(NC)"
	@echo ""
	@echo "$(YELLOW)Next Steps - Test the SCP:$(NC)"
	@echo "  1. If testing with current account, uncomment scp_account_attachments in test-case-2.tfvars"
	@echo "  2. Try to create a resource in a denied region:"
	@echo "     $(BLUE)aws s3api create-bucket --bucket test-bucket-$$(date +%s) --region eu-west-1 --create-bucket-configuration LocationConstraint=eu-west-1$(NC)"
	@echo "  3. You should receive an access denied error"
	@echo ""
	@echo "$(YELLOW)View the denial in CloudTrail Lake:$(NC)"
	@echo "  Run this query in CloudTrail Lake:"
	@echo "  $(BLUE)SELECT eventTime, eventName, awsRegion, errorCode, errorMessage$(NC)"
	@echo "  $(BLUE)FROM <event-data-store-id>$(NC)"
	@echo "  $(BLUE)WHERE awsRegion NOT IN ('us-east-1', 'us-west-2') AND errorCode LIKE '%Unauthorized%'$(NC)"
	@echo "  $(BLUE)ORDER BY eventTime DESC$(NC)"

test-case-3: ## Run test case 3: Protect security services
	@echo "$(GREEN)╔═══════════════════════════════════════════════════════════╗$(NC)"
	@echo "$(GREEN)║  TEST CASE 3: Protect Security Services                  ║$(NC)"
	@echo "$(GREEN)╚═══════════════════════════════════════════════════════════╝$(NC)"
	@echo ""
	@echo "$(BLUE)This test will:$(NC)"
	@echo "  1. Create a 'Security' OU"
	@echo "  2. Apply an SCP that prevents deletion of CloudTrail, GuardDuty, SecurityHub"
	@echo "  3. Attach the SCP to the Security OU"
	@echo ""
	@$(MAKE) apply TEST_CASE=3
	@echo ""
	@echo "$(GREEN)✓ Test Case 3 Applied!$(NC)"
	@echo ""
	@echo "$(YELLOW)Next Steps - Test the SCP:$(NC)"
	@echo "  1. If testing with current account, uncomment scp_account_attachments in test-case-3.tfvars"
	@echo "  2. First, create a CloudTrail (if you don't have one):"
	@echo "     $(BLUE)aws cloudtrail create-trail --name test-trail --s3-bucket-name your-bucket$(NC)"
	@echo "  3. Try to delete or stop the trail:"
	@echo "     $(BLUE)aws cloudtrail stop-logging --name test-trail$(NC)"
	@echo "  4. You should receive an access denied error"
	@echo ""
	@echo "$(YELLOW)View the denial in CloudTrail Lake:$(NC)"
	@echo "  Run this query in CloudTrail Lake:"
	@echo "  $(BLUE)SELECT eventTime, eventName, errorCode, errorMessage, userIdentity.principalId$(NC)"
	@echo "  $(BLUE)FROM <event-data-store-id>$(NC)"
	@echo "  $(BLUE)WHERE eventName IN ('DeleteTrail', 'StopLogging', 'DeleteDetector') AND errorCode = 'AccessDenied'$(NC)"
	@echo "  $(BLUE)ORDER BY eventTime DESC$(NC)"

clean: ## Remove Terraform state and cache files
	@echo "$(RED)Cleaning up Terraform files...$(NC)"
	@rm -rf .terraform/
	@rm -f .terraform.lock.hcl
	@rm -f terraform.tfstate*
	@echo "$(GREEN)✓ Cleanup complete$(NC)"

show: ## Show current Terraform state
	@terraform show

output: ## Show Terraform outputs
	@terraform output

check-org: ## Check if AWS Organization is enabled
	@echo "$(BLUE)Checking AWS Organization status...$(NC)"
	@aws organizations describe-organization 2>/dev/null && echo "$(GREEN)✓ AWS Organization is enabled$(NC)" || echo "$(RED)✗ AWS Organization is not enabled. Please enable it first.$(NC)"

setup-cloudshell: ## Setup AWS CloudShell environment
	@echo "$(BLUE)Setting up AWS CloudShell environment...$(NC)"
	@terraform version || (echo "$(YELLOW)Installing Terraform...$(NC)" && ./scripts/install-terraform.sh)
	@echo "$(GREEN)✓ CloudShell environment ready$(NC)"
