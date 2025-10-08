# AWS Organizations with Terraform - Learning Lab

A hands-on learning project for understanding AWS Organizations and Service Control Policies (SCPs) using Infrastructure as Code with Terraform.

## 🎯 Learning Objectives

By completing this lab, you will:

1. **Understand AWS Organizations structure** - Learn how to create and manage Organizational Units (OUs)
2. **Master Service Control Policies** - Create, apply, and test SCPs that restrict AWS actions
3. **Use Infrastructure as Code** - Manage AWS Organizations using Terraform
4. **Verify policy enforcement** - Test SCP deny conditions and view access denials in CloudTrail Lake
5. **Apply security best practices** - Implement common security controls using SCPs

## 📋 Prerequisites

- AWS Account with Organizations enabled (must be the management account)
- AWS CloudShell access or local AWS CLI configured
- Basic understanding of AWS services and IAM policies
- CloudTrail Lake configured (for viewing access denial events)

## 🏗️ Project Structure

```
.
├── main.tf                    # Core Terraform configuration
├── variables.tf               # Input variable definitions
├── outputs.tf                 # Output definitions
├── Makefile                   # Automation commands
├── test-cases/
│   ├── test-case-1.tfvars    # Test: Deny large EC2 instances
│   ├── test-case-2.tfvars    # Test: Deny non-approved regions
│   └── test-case-3.tfvars    # Test: Protect security services
└── scripts/
    └── install-terraform.sh   # Terraform installation for CloudShell
```

## 🚀 Quick Start (AWS CloudShell)

### Step 1: Setup

```bash
# Clone or upload this repository to CloudShell
cd organizations_terraform_sample

# Install Terraform (if not already installed)
chmod +x scripts/install-terraform.sh
./scripts/install-terraform.sh
source ~/.bashrc

# Verify setup
make check-org
```

### Step 2: Initialize Terraform

```bash
make init
```

### Step 3: Run a Test Case

```bash
# Choose one of the test cases
make test-case-1   # Deny large EC2 instances
make test-case-2   # Deny non-approved regions
make test-case-3   # Protect security services
```

## 📚 Test Cases Explained

### Test Case 1: Deny Large EC2 Instances

**Learning Focus:** Understand resource-based SCP restrictions

**What it does:**
- Creates a "Development" OU
- Applies an SCP that denies launching specific large instance types (c5.large, m5.large, etc.)
- Demonstrates cost control and resource governance

**How to run:**
```bash
make test-case-1
```

**How to test the SCP:**

1. **Apply to your current account** (optional):
   - Edit `test-cases/test-case-1.tfvars`
   - Uncomment the `scp_account_attachments` section
   - Replace `123456789012` with your account ID
   - Run: `make apply TEST_CASE=1`

2. **Attempt to launch a denied instance:**
   ```bash
   aws ec2 run-instances \
     --instance-type c5.large \
     --image-id ami-0c55b159cbfafe1f0 \
     --count 1 \
     --region us-east-1
   ```

3. **Expected result:** `Client.UnauthorizedOperation` error

4. **View in CloudTrail Lake:**
   ```sql
   SELECT
     eventTime,
     eventName,
     errorCode,
     errorMessage,
     userIdentity.principalId
   FROM <your-event-data-store-id>
   WHERE eventName = 'RunInstances'
     AND errorCode = 'Client.UnauthorizedOperation'
     AND eventTime > 'YYYY-MM-DD HH:MM:SS'
   ORDER BY eventTime DESC
   ```

---

### Test Case 2: Deny Non-Approved Regions

**Learning Focus:** Implement geographic restrictions using SCPs

**What it does:**
- Creates a "Production" OU
- Applies an SCP that allows operations only in us-east-1 and us-west-2
- Demonstrates compliance with data residency requirements

**How to run:**
```bash
make test-case-2
```

**How to test the SCP:**

1. **Apply to your current account** (optional):
   - Edit `test-cases/test-case-2.tfvars`
   - Uncomment the `scp_account_attachments` section
   - Replace `123456789012` with your account ID
   - Run: `make apply TEST_CASE=2`

2. **Attempt to create a resource in a denied region:**
   ```bash
   aws s3api create-bucket \
     --bucket test-scp-bucket-$(date +%s) \
     --region eu-west-1 \
     --create-bucket-configuration LocationConstraint=eu-west-1
   ```

3. **Expected result:** Access denied error

4. **View in CloudTrail Lake:**
   ```sql
   SELECT
     eventTime,
     eventName,
     awsRegion,
     errorCode,
     errorMessage
   FROM <your-event-data-store-id>
   WHERE awsRegion NOT IN ('us-east-1', 'us-west-2')
     AND errorCode LIKE '%Unauthorized%'
     AND eventTime > 'YYYY-MM-DD HH:MM:SS'
   ORDER BY eventTime DESC
   ```

---

### Test Case 3: Protect Security Services

**Learning Focus:** Use SCPs to enforce security baseline

**What it does:**
- Creates a "Security" OU
- Applies an SCP that prevents deletion/modification of CloudTrail, GuardDuty, and SecurityHub
- Demonstrates security control enforcement

**How to run:**
```bash
make test-case-3
```

**How to test the SCP:**

1. **Setup a CloudTrail trail** (if you don't have one):
   ```bash
   # Create S3 bucket for CloudTrail
   BUCKET_NAME="cloudtrail-logs-$(aws sts get-caller-identity --query Account --output text)"
   aws s3 mb s3://${BUCKET_NAME} --region us-east-1

   # Create CloudTrail
   aws cloudtrail create-trail \
     --name test-trail \
     --s3-bucket-name ${BUCKET_NAME}

   # Start logging
   aws cloudtrail start-logging --name test-trail
   ```

2. **Apply to your current account:**
   - Edit `test-cases/test-case-3.tfvars`
   - Uncomment the `scp_account_attachments` section
   - Replace `123456789012` with your account ID
   - Run: `make apply TEST_CASE=3`

3. **Attempt to stop CloudTrail logging:**
   ```bash
   aws cloudtrail stop-logging --name test-trail
   ```

4. **Expected result:** `AccessDenied` error

5. **View in CloudTrail Lake:**
   ```sql
   SELECT
     eventTime,
     eventName,
     errorCode,
     errorMessage,
     userIdentity.principalId
   FROM <your-event-data-store-id>
   WHERE eventName IN ('DeleteTrail', 'StopLogging', 'DeleteDetector', 'DisableSecurityHub')
     AND errorCode = 'AccessDenied'
     AND eventTime > 'YYYY-MM-DD HH:MM:SS'
   ORDER BY eventTime DESC
   ```

---

## 🔍 Viewing Denials in CloudTrail Lake

### Prerequisites

Before viewing access denials, ensure CloudTrail Lake is configured:

1. Navigate to **CloudTrail** in AWS Console
2. Click **Lake** → **Event data stores**
3. Create an event data store if you don't have one
4. Note your **Event data store ID**

### Running Queries

1. Go to **CloudTrail** → **Lake** → **Query**
2. Select your event data store
3. Use the SQL queries provided in each test case
4. Replace `<your-event-data-store-id>` with your actual ID
5. Update the timestamp to your testing timeframe

### Example Generic Query

```sql
SELECT
  eventTime,
  eventName,
  eventSource,
  awsRegion,
  errorCode,
  errorMessage,
  userIdentity.principalId,
  userIdentity.arn
FROM <your-event-data-store-id>
WHERE errorCode IN ('AccessDenied', 'UnauthorizedOperation', 'Client.UnauthorizedOperation')
  AND eventTime > TIMESTAMP '2025-01-01 00:00:00'
ORDER BY eventTime DESC
LIMIT 50
```

### Understanding Results

**Key fields to examine:**
- `eventName`: The AWS API call that was denied
- `errorCode`: The specific error type
- `errorMessage`: Detailed explanation of why it was denied
- `userIdentity`: Who attempted the action
- `awsRegion`: Where the action was attempted

## 🛠️ Make Commands

| Command | Description |
|---------|-------------|
| `make help` | Show all available commands |
| `make init` | Initialize Terraform |
| `make validate` | Validate Terraform configuration |
| `make fmt` | Format Terraform files |
| `make plan TEST_CASE=N` | Preview changes for test case N |
| `make apply TEST_CASE=N` | Apply test case N |
| `make test-case-1` | Run test case 1 with instructions |
| `make test-case-2` | Run test case 2 with instructions |
| `make test-case-3` | Run test case 3 with instructions |
| `make destroy TEST_CASE=N` | Destroy resources for test case N |
| `make show` | Show current Terraform state |
| `make output` | Display Terraform outputs |
| `make check-org` | Verify Organizations is enabled |
| `make clean` | Remove Terraform cache and state |

## 📖 Understanding the Code

### Variable Parameterization

The project uses maps to parameterize all resources:

```hcl
organizational_units = {
  key_name = {
    name      = "OU Display Name"
    parent_id = "" # Empty = root, or specify another OU ID
  }
}
```

### SCP Structure

SCPs follow standard IAM policy syntax with Deny statements:

```hcl
service_control_policies = {
  policy_key = {
    name        = "PolicyName"
    description = "What this policy does"
    policy = {
      Version = "2012-10-17"
      Statement = [
        {
          Effect   = "Deny"
          Action   = ["service:Action"]
          Resource = "*"
          Condition = { ... }
        }
      ]
    }
  }
}
```

### Attachments

Link policies to OUs or accounts:

```hcl
scp_ou_attachments = {
  attachment_key = {
    policy_key = "my_policy"
    ou_key     = "my_ou"
  }
}

scp_account_attachments = {
  attachment_key = {
    policy_key = "my_policy"
    account_id = "123456789012"
  }
}
```

## 🎓 Learning Exercises

### Exercise 1: Create Your Own SCP

1. Create a new `.tfvars` file in `test-cases/`
2. Define an SCP that denies deletion of S3 buckets
3. Apply it to a test OU
4. Verify by attempting to delete a bucket

### Exercise 2: Combine Multiple Restrictions

1. Modify a test case to include multiple SCPs
2. Attach different policies to different OUs
3. Observe how they combine (remember: deny always wins)

### Exercise 3: Conditional Policies

1. Create an SCP that only applies during business hours
2. Use condition keys like `aws:CurrentTime`
3. Test the policy during and outside the specified window

## 🔒 Security Best Practices

1. **Test in non-production first** - Always test SCPs in development before production
2. **Use explicit deny** - SCPs should use Deny effects, not Allow
3. **Start with least privilege** - Begin restrictive, then relax as needed
4. **Monitor CloudTrail** - Always check CloudTrail Lake for unexpected denials
5. **Document exceptions** - Keep track of why certain actions are allowed/denied
6. **Use OU hierarchy** - Organize accounts logically in OUs for easier policy management

## 🧹 Cleanup

To remove all resources:

```bash
# For specific test case
make destroy TEST_CASE=1

# Clean all Terraform files
make clean
```

**⚠️ Important:** SCPs are detached before OUs are deleted. Ensure you're not running this in production!

## 🐛 Troubleshooting

### Error: "Organizations is not enabled"
**Solution:** Run `aws organizations enable-all-features` or enable in the AWS Console

### Error: "Insufficient permissions"
**Solution:** Ensure you're running from the management account with appropriate permissions

### Error: "Cannot delete OU with accounts"
**Solution:** Move or remove accounts from the OU before deleting it

### SCPs not taking effect
**Solution:**
- Wait a few minutes for propagation
- Verify the account is actually in the target OU
- Check if there's an Allow policy at a higher level

## 📚 Additional Resources

- [AWS Organizations Documentation](https://docs.aws.amazon.com/organizations/)
- [Service Control Policies Guide](https://docs.aws.amazon.com/organizations/latest/userguide/orgs_manage_policies_scps.html)
- [SCP Examples](https://docs.aws.amazon.com/organizations/latest/userguide/orgs_manage_policies_scps_examples.html)
- [CloudTrail Lake Query Syntax](https://docs.aws.amazon.com/awscloudtrail/latest/userguide/query-syntax.html)
- [Terraform AWS Provider](https://registry.terraform.io/providers/hashicorp/aws/latest/docs)

## 📝 License

This project is licensed under the MIT License - see the [LICENSE](LICENSE) file for details.

## 🤝 Contributing

This is a learning resource. Feel free to:
- Add more test cases
- Improve documentation
- Share your learning experiences
- Report issues or suggest improvements

---

**Happy Learning! 🚀**
