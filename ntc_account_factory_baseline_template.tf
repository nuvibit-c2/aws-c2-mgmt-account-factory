# =====================================================================================================================
# NTC ACCOUNT BASELINE TEMPLATES - STATEFUL ACCOUNT GOVERNANCE
# =====================================================================================================================
# Establish and maintain consistent configurations, guardrails, and security controls across AWS accounts
#
# PURPOSE OF BASELINE TEMPLATES:
# -------------------------------
# Account Baseline is designed for ONGOING, STATEFUL governance that maintains the desired state
# of your AWS accounts through CI/CD pipelines and Terraform. These are managed configurations that:
#
#   ✓ Maintain Terraform state for drift detection and remediation
#   ✓ Execute on schedules or on-demand to enforce compliance
#   ✓ Apply comprehensive security and governance controls
#   ✓ Continuously reconcile actual state with desired state
#   ✓ Support updates and version evolution over time
#   ✓ Ideal for resources requiring ongoing management and monitoring
#
# BASELINE vs. LIFECYCLE (Key Differences):
# ------------------------------------------
#   Account Baseline:                     | Account Lifecycle:
#   • CI/CD-driven (proactive)            | • Event-driven (reactive)
#   • Continuous management               | • One-time execution
#   • Stateful (tracked in Terraform)     | • Stateless (no Terraform state)
#   • Terraform-based configuration       | • Lambda-based automation
#   • Comprehensive governance            | • Fast, targeted operations
#   • Drift detection and remediation     | • "Set it and forget it"
#   • Scheduled or on-demand execution    | • Event-triggered execution
#
# WHEN TO USE BASELINE (vs. LIFECYCLE):
# --------------------------------------
#   Use Baseline for:                     | Use Lifecycle for:
#   ✓ IAM roles and policies              | ✓ Enable opt-in regions
#   ✓ Security baselines (AWS Config)     | ✓ Delete default VPCs
#   ✓ Networking baseline (VPC, Route53)  | ✓ Increase service quotas
#   ✓ Cross-account access roles          | ✓ Configure Enterprise Support
#   ✓ OIDC providers for CI/CD            | ✓ Create IAM account alias
#   ✓ Any resource needing updates        | ✓ One-time setup tasks
#   ✓ Resources requiring drift detection | ✓ Irreversible actions
#
# WHAT ARE BASELINE TEMPLATES?
# -----------------------------
# Baseline templates are Terraform configurations deployed via NTC Account Factory that:
#   - Define desired state for account resources
#   - Execute in targeted accounts based on OU path, tags, or names
#   - Run across multiple regions with region-aware context
#   - Maintain state files for drift detection
#   - Automatically remediate configuration drift on schedule
#   - Support cross-account orchestration for centralized services
#
# HOW IT WORKS:
# -------------
# 1. Terraform code stored in S3 defines desired account configuration
# 2. CodePipeline orchestrates deployment to targeted accounts
# 3. CodeBuild executes Terraform with injected account context variables
# 4. Terraform state stored in S3 tracks resource configuration
# 5. Scheduled execution ensures continuous compliance
# 6. Drift detection identifies and remediates unauthorized changes
#
# ARCHITECTURE:
# -------------
#   Terraform Code → S3 Bucket → CodePipeline → CodeBuild → Member Account(s)
#        (Git)          ↓             ↓            ↓            (Assume Role)
#                   Versioned     Orchestration  Execution
#                                      ↓            ↓
#                                 EventBridge   Terraform
#                                  (Schedule)    State (S3)
#
# WHY USE BASELINE TEMPLATES?
# ----------------------------
# ✓ Consistency: Standardized controls across all accounts
# ✓ Compliance: Continuous enforcement of security and governance
# ✓ Drift Detection: Automatically identify and fix unauthorized changes
# ✓ Scalability: Manage hundreds of accounts from single configuration
# ✓ Version Control: Track changes to governance policies over time
# ✓ Flexibility: Target specific accounts by OU, tags, or names
# ✓ Multi-Region: Deploy same configuration across multiple regions
# ✓ State Management: Terraform tracks resource lifecycle
# ✓ Cross-Account: Orchestrate resources in multiple accounts
# ✓ Auditability: Complete trail of what was deployed and when
#
# STANDARD TEMPLATES PROVIDED:
# -----------------------------
# 1. iam_role                   - Cross-account access roles, instance profiles
# 2. aws_config                 - AWS Config recorders, rules, compliance monitoring
# 3. openid_connect             - OIDC providers for CI/CD (GitHub, GitLab, Spacelift)
# 4. tfstate_backend            - Terraform state management infrastructure
# 5. backup                     - Local AWS Backup vaults, KMS keys and backup/restore roles
# 6. account_hardening          - Account-level security settings (Security Hub FSBP controls)
#
# EXECUTION MODEL:
# ----------------
# Baselines execute via CodePipeline on:
#   • Initial deployment (when baseline is created)
#   • Scheduled intervals (e.g., every 24 hours for drift remediation)
#   • Manual triggers (on-demand execution)
#   • Code changes (when baseline templates are updated)
#
# REGIONAL DEPLOYMENT:
# --------------------
# The same baseline content executes in each configured region with:
#   • var.current_region: The region being deployed to
#   • var.main_region: The primary region for the account
#   • var.is_current_region_main_region: Boolean flag for region logic
#
# Global resources (IAM) should only be created in the main region:
#   resource "aws_iam_role" "example" {
#     count = var.is_current_region_main_region ? 1 : 0
#     # Only created in main region to avoid conflicts
#   }
#
# Regional resources get created in each region:
#   resource "aws_s3_bucket" "logs" {
#     bucket = "${var.current_account_id}-logs-${var.current_region}"
#     # Created in each region with region-specific naming
#   }
#
# INJECTED VARIABLES:
# -------------------
# Account Factory automatically provides these variables to all baseline templates:
#   • var.current_region: AWS region where baseline is deployed
#   • var.main_region: Primary region for the account
#   • var.partition: AWS partition (aws, aws-cn, aws-us-gov)
#   • var.is_current_region_main_region: Boolean for main region logic
#   • var.current_account_id: AWS account ID
#   • var.current_account_name: Account name
#   • var.current_account_email: Account email
#   • var.current_account_ou_path: Organizational unit path
#   • var.current_account_tags: Account tags (map)
#   • var.current_account_alternate_contacts: Alternate contacts (list)
#   • var.current_account_customer_values: Custom account values
#   • var.baseline_parameters: Scope-specific configuration parameters
#
# ACCOUNT TARGETING:
# ------------------
# Baselines can be precisely scoped to specific accounts using:
#   • OU paths: Apply to all accounts in specific organizational units
#   • Account names: Target specific accounts by name patterns
#   • Tags: Filter accounts by tag key-value pairs
#   • Exclusions: Explicitly exclude accounts from baseline
#
# Example scoping:
#   scope_include_accounts_by_ou_path = ["/root/production"]
#   scope_include_accounts_by_tags    = {Environment = "prod"}
#   scope_exclude_accounts_by_names   = ["prod-exception-account"]
#
# CROSS-ACCOUNT ORCHESTRATION:
# -----------------------------
# Baselines can assume roles in other accounts to configure centralized services:
#   • Transit Gateway attachments in connectivity account
#   • DNS subdomain delegations in Route53 account
#   • Security group rules in security account
#
# Example provider configuration:
#   baseline_assume_role_providers = [{
#     configuration_alias = "connectivity"
#     role_arn            = "arn:${local.current_partition}:iam::123456789012:role/ntc-account-baseline-role"
#     session_name        = "NTCBaselineRole"
#   }]
#
# BEST PRACTICES:
# ---------------
# ✓ Test baseline changes in non-production accounts first
# ✓ Use version control for all baseline templates
# ✓ Keep templates modular and reusable
# ✓ Document purpose and requirements of each template
# ✓ Use consistent naming conventions across accounts
# ✓ Leverage injected variables for dynamic configuration
# ✓ Deploy global resources only in main region
# ✓ Schedule regular baseline execution for drift remediation
# ✓ Monitor CodePipeline execution for failures
# ✓ Use baseline_parameters for environment-specific config
#
# DECOMMISSIONING:
# ----------------
# When removing baselines:
#   ⚠️  Set appropriate decommission flags to destroy resources
#   ⚠️  Consider impact on dependent resources
#   ⚠️  Backup state files before decommissioning
#   ⚠️  Decommission in non-production first to test
#
# DEPLOYMENT NOTES:
# -----------------
# ⚠️  Baseline applies to ALL accounts matching scope criteria
# ⚠️  Changes to baseline templates trigger automatic redeployment
# ⚠️  Terraform state is maintained per account per region for the account baseline
# ⚠️  Manual changes to baseline-managed resources will be reverted on next run
#
# =====================================================================================================================
locals {
  # spacelift oidc subjects per token scope for the stack of each account (incl. additional stacks from customer values)
  # - 'read': proposed runs (plans of unreviewed branches) and the planning phase of tracked runs without autodeploy
  # - 'write': tracked runs (apply phase), tasks, destroy and testing runs
  # https://docs.spacelift.io/integrations/cloud-providers/oidc#standard-claims
  # the space id is taken from the account factory stack, all aws-c2 stacks must be in the same spacelift space
  # '$${...}' is resolved by the account baseline, '${...}' by this stack
  spacelift_oidc_subjects_encoded = { for scope in ["read", "write"] : scope => <<EOT
flatten([
  [
    "space:${var.spacelift_space_id}:stack:$${var.current_account_name}:*:scope:${scope}"
  ],
  [
    for subject in try(var.current_account_customer_values.additional_oidc_subjects, []) : "space:${var.spacelift_space_id}:stack:$${subject}:*:scope:${scope}"
  ]
])
EOT
  }
}

module "ntc_account_baseline_templates" {
  source = "github.com/nuvibit-terraform-collection/terraform-aws-ntc-account-baseline-templates?ref=4.7.1"

  # -----------------------------------------------------------------------------------------------------------------
  # ACCOUNT BASELINE TEMPLATES
  # -----------------------------------------------------------------------------------------------------------------
  # Define Terraform-based configurations to maintain desired state across accounts
  # Templates execute via CodePipeline and maintain state for drift detection
  # Reference: https://docs.nuvibit.com/ntc-building-blocks/templates/ntc-account-baseline-templates/
  # -----------------------------------------------------------------------------------------------------------------
  account_baseline_templates = [
    # -----------------------------------------------------------------------------------------------------------------
    # TEMPLATE 1: IAM Monitoring Reader Role
    # -----------------------------------------------------------------------------------------------------------------
    # PURPOSE: Create cross-account IAM role for CloudWatch and monitoring access
    # 
    # WHAT IT DOES:
    #   - Creates an IAM role in each member account
    #   - Grants read-only access to CloudWatch, X-Ray, and monitoring services
    #   - Allows management/monitoring account to assume this role
    #   - Enables centralized monitoring without sharing credentials
    # 
    # USE CASES:
    #   ✓ Centralized CloudWatch dashboard across multiple accounts
    #   ✓ Cross-account log aggregation and analysis
    #   ✓ Unified observability platform for entire organization
    #   ✓ Security monitoring and alerting from dedicated account
    #   ✓ Cost optimization through centralized monitoring tools
    # 
    # TEMPLATE TYPE: iam_role
    #   The iam_role template creates IAM roles with configurable:
    #   - Trust policy (who can assume the role)
    #   - Permission policy (what the role can do)
    #   - Role attributes (name, path, session duration)
    #   - Instance profile (optional, for EC2)
    # 
    # CONFIGURATION:
    #   role_name: CloudWatch-CrossAccountSharingRole
    #     - Standard AWS role name for CloudWatch cross-account access
    #     - Used by AWS CloudWatch console for cross-account functionality
    #     - Must match role name expected by CloudWatch UI
    #   
    #   policy_json: Custom monitoring policy (defined below)
    #     - Read-only access to CloudWatch metrics, logs, dashboards
    #     - X-Ray trace analysis and service graph access
    #     - EC2 and ELB describe permissions for context
    #     - No write permissions (read-only monitoring)
    #   
    #   role_principal_type: AWS
    #     - Allows specific AWS accounts to assume this role
    #     - Used for cross-account access patterns
    #   
    #   role_principal_identifiers: [management_account_id]
    #     - List of AWS account IDs that can assume this role
    #     - Typically your organization management or monitoring account
    #     - Add multiple accounts if you have dedicated monitoring accounts
    # -----------------------------------------------------------------------------------------------------------------
    {
      file_name     = "iam_monitoring_reader"
      template_name = "iam_role"
      iam_role_inputs = {
        role_name  = "CloudWatch-CrossAccountSharingRole"
        policy_arn = "arn:${local.current_partition}:iam::aws:policy/CloudWatchReadOnlyAccess"
        # alternative: custom policy JSON for more granular control
        policy_json         = ""
        role_principal_type = "AWS"
        # grant permission to assume role in member account
        role_principal_identifiers = [
          local.current_account_id # replace with your monitoring account
        ]
      }
    },
    # -----------------------------------------------------------------------------------------------------------------
    # TEMPLATE 2: IAM Instance Profile for EC2
    # -----------------------------------------------------------------------------------------------------------------
    # PURPOSE: Create IAM instance profile for EC2 instances with Systems Manager access
    # 
    # WHAT IT DOES:
    #   - Creates an IAM role that EC2 instances can assume
    #   - Creates an instance profile (EC2-specific wrapper for IAM role)
    #   - Grants AWS Systems Manager (SSM) permissions
    #   - Enables Session Manager for secure shell access without SSH keys
    # 
    # USE CASES:
    #   ✓ Replace SSH key management with AWS SSM Session Manager
    #   ✓ Centralized EC2 instance management via Systems Manager
    #   ✓ Secure shell access without opening port 22 (SSH)
    #   ✓ Patch management through SSM Patch Manager
    #   ✓ Run commands across fleet of instances
    #   ✓ Inventory and configuration management
    # 
    # WHAT IS AN INSTANCE PROFILE?
    #   - AWS IAM construct that passes IAM role to EC2 instance
    #   - Required for EC2 instances to assume IAM roles
    #   - One-to-one relationship with IAM role
    #   - Attached to EC2 instance at launch or afterwards
    # 
    # TEMPLATE TYPE: iam_role with instance profile
    #   Same iam_role template as monitoring reader, but with:
    #   - role_is_instance_profile: true (creates instance profile)
    #   - role_principal_type: Service (allows EC2 service to assume)
    # 
    # CONFIGURATION:
    #   role_name: ntc-ssm-instance-profile
    #     - Used both as role name and instance profile name
    #     - Attach this to EC2 instances via launch template or console
    #   
    #   policy_arn: AmazonSSMManagedInstanceCore
    #     - AWS managed policy for Systems Manager core functionality
    #     - Enables Session Manager, Run Command, Patch Manager
    #     - No need to maintain custom policy for common use case
    #   
    #   role_principal_type: Service
    #     - Allows AWS services (not accounts) to assume role
    #     - Required for instance profiles
    #   
    #   role_principal_identifiers: ["ec2.amazonaws.com"]
    #     - Allows EC2 service to assume this role
    #     - Dynamically constructed using partition DNS suffix
    #     - Works across different AWS partitions (commercial, GovCloud, China)
    #   
    #   role_is_instance_profile: true
    #     - Creates instance profile in addition to IAM role
    #     - Makes role attachable to EC2 instances
    # 
    # DEPLOYMENT:
    #   - Created in main region only (IAM is global)
    #   - Deployed to all accounts matching baseline scope
    #   - Immediately available for EC2 instance attachment
    #   - Existing instances need restart to pick up profile
    # 
    # USAGE EXAMPLE:
    #   # In EC2 launch template or instance configuration:
    #   resource "aws_instance" "example" {
    #     instance_type        = "t3.micro"
    #     iam_instance_profile = "ntc-ssm-instance-profile"
    #     # EC2 instance can now use Systems Manager
    #   }
    # 
    # PREREQUISITES:
    #   - SSM agent installed on EC2 instances (default on Amazon Linux 2/2023)
    #   - Instances need outbound internet access or VPC endpoints for SSM
    #   - Systems Manager VPC endpoints if using private subnets
    # -----------------------------------------------------------------------------------------------------------------
    {
      file_name     = "iam_instance_profile"
      template_name = "iam_role"
      iam_role_inputs = {
        role_name           = "ntc-ssm-instance-profile"
        policy_arn          = "arn:${local.current_partition}:iam::aws:policy/AmazonSSMManagedInstanceCore"
        role_principal_type = "Service"
        # grant permission to assume role in member account
        role_principal_identifiers = ["ec2.amazonaws.com"]
        # (optional) set to true to create an instance profile
        role_is_instance_profile = true
      }
    },
    # -----------------------------------------------------------------------------------------------------------------
    # TEMPLATE 3: OIDC Provider for CI/CD Integration
    # -----------------------------------------------------------------------------------------------------------------
    # PURPOSE: Configure OpenID Connect (OIDC) identity provider for passwordless CI/CD authentication
    # 
    # WHAT IT DOES:
    #   - Creates an IAM OIDC identity provider for your CI/CD platform
    #   - Creates an IAM role that CI/CD platform can assume without credentials
    #   - Configures trust policy with specific subject claims for security
    #   - Enables keyless authentication (no long-lived access keys)
    # 
    # USE CASES:
    #   ✓ Secure Terraform/OpenTofu deployments from CI/CD platforms
    #   ✓ Replace static AWS access keys with temporary credentials
    #   ✓ Scope access to specific CI/CD pipelines, repositories, or environments
    #   ✓ Audit CI/CD activity via CloudTrail (role assumption events)
    #   ✓ Automatically rotate credentials (no key management)
    # 
    # WHAT IS OIDC?
    #   OpenID Connect allows external identity providers (like Spacelift, GitHub Actions,
    #   GitLab CI, Terraform Cloud) to authenticate to AWS without storing long-lived credentials.
    #   
    #   How it works:
    #   1. CI/CD platform generates signed JWT token with claims (issuer, subject, audience)
    #   2. AWS validates token signature with OIDC provider's public keys
    #   3. AWS verifies token claims match role's trust policy conditions
    #   4. AWS issues temporary STS credentials (valid for max session duration)
    #   5. CI/CD uses temporary credentials to deploy infrastructure
    #   6. Credentials automatically expire after session duration
    # 
    # TEMPLATE TYPE: openid_connect
    #   Creates both OIDC provider and associated IAM role with:
    #   - Provider configuration (URL, audience, thumbprint)
    #   - Role trust policy (who can assume via OIDC)
    #   - Subject claim filters (which CI/CD jobs can assume)
    #   - Permission policy (what the role can do)
    # 
    # CONFIGURATION PARAMETERS:
    #   provider: <oidc-provider-url>
    #     - OIDC endpoint URL of your CI/CD platform
    #     - Examples: "nuvibit.app.spacelift.io", "token.actions.githubusercontent.com"
    #     - Must match the issuer claim in JWT tokens
    #   
    #   audience: <expected-audience>
    #     - Expected audience claim in OIDC token
    #     - Often matches provider URL for security
    #     - Some platforms use different audience values
    #   
    #   role_name: <iam-role-name>
    #     - IAM role name that CI/CD platform will assume
    #     - Use consistent naming across accounts for easier management
    #     - Example: "ntc-oidc-cicd-role" or "ntc-oidc-spacelift-role"
    #   
    #   role_max_session_in_hours: 1
    #     - Maximum duration for temporary credentials (1-12 hours)
    #     - 1 hour is typical for most Terraform/OpenTofu deployments
    #     - Increase if your deployments take longer
    #     - Shorter duration = better security, longer duration = more flexibility
    #   
    #   permission_policy_arn: <policy-arn>
    #     - AWS managed or customer managed policy ARN
    #     - Defines what the CI/CD role can do in the account
    #     - 'AdministratorAccess' is a typical policy for CI/CD pipelines
    #     - Least privilege is challenging for infrastructure pipelines (unpredictable resource needs)
    #     - Consider least privilege only if required by compliance (reduces pipeline flexibility)
    #   
    #   subject_list / subject_list_encoded: Claims filtering
    #     - CRITICAL SECURITY CONTROL: Limits which CI/CD jobs can assume role
    #     - Without proper subjects, ANY user on the CI/CD platform could access account
    #     - Use subject_list for simple static subjects
    #     - Use subject_list_encoded for dynamic/computed subjects
    #     - Supports Terraform expressions and injected variables
    # 
    # SUBJECT CLAIM STRUCTURE (Platform-Specific):
    #   
    #   Spacelift:
    #   Format: "space:SPACE_ID:stack:STACK_ID:run_type:RUN_TYPE:scope:RUN_PHASE"
    #   Examples:
    #     - "space:my-org-01ABC:stack:prod-app:*" → Only "prod-app" stack
    #     - "space:my-org-01ABC:stack:*:run_type:PROPOSED" → Any stack, plan only
    #   
    #   GitHub Actions:
    #   Format: "repo:ORG/REPO:environment:ENV" or "repo:ORG/REPO:ref:refs/heads/BRANCH"
    #   Examples:
    #     - "repo:myorg/myrepo:environment:production" → Production environment
    #     - "repo:myorg/myrepo:ref:refs/heads/main" → Main branch only
    #   
    #   GitLab CI:
    #   Format: "project_path:GROUP/PROJECT:ref_type:branch:ref:BRANCH"
    #   Examples:
    #     - "project_path:mygroup/myproject:ref_type:branch:ref:main"
    #     - "project_path:mygroup/*:ref_type:branch:ref:main" → All projects in group
    #   
    #   Terraform Cloud:
    #   Format: "organization:ORG:project:PROJECT:workspace:WORKSPACE:run_phase:PHASE"
    #   Examples:
    #     - "organization:myorg:project:prod:workspace:app:run_phase:apply"
    #     - "organization:myorg:project:*:workspace:*:run_phase:*" → All workspaces
    #   
    #   ⚠️  Wildcards (*) allow flexibility but reduce security - use sparingly!
    # 
    # ADVANCED: subject_list_encoded
    #   Uses Terraform expressions to dynamically generate subject list:
    #   - Reference injected variables: var.current_account_name, var.current_account_tags
    #   - Access account metadata: var.current_account_customer_values
    #   - Allows per-account customization without changing baseline code
    #   - Supports complex logic (flatten, for loops, conditionals)
    #   
    #   Example (Spacelift with dynamic subjects):
    #   ```hcl
    #   subject_list_encoded = <<EOT
    #   flatten([
    #     ["space:my-org:stack:$${var.current_account_name}:*"],
    #     [for stack in try(var.current_account_customer_values.additional_stacks, []) :
    #       "space:my-org:stack:$${stack}:*"
    #     ]
    #   ])
    #   EOT
    #   ```
    # 
    # EXAMPLE: Account Customer Values for Additional Subjects
    #   When creating account, provide custom values to grant access to multiple pipelines:
    #   ```json
    #   {
    #     "additional_oidc_subjects": [
    #       "shared-networking-stack",
    #       "security-baseline-stack"
    #     ]
    #   }
    #   ```
    #   Both the account's main stack AND these additional stacks can deploy.
    # 
    # SECURITY BEST PRACTICES:
    #   ⚠️  CRITICAL: Always use specific subject claims - never allow "*:*:*"
    #   ⚠️  Never use wildcard for all fields (allows any platform user to access account)
    #   ⚠️  Consider permission_boundary_arn for additional guardrails if required by compliance
    #   ⚠️  Rotate OIDC provider thumbprints if platform changes certificates
    #   ⚠️  Test with broad wildcards first, then narrow down for production
    # 
    # COMMON OIDC PROVIDER CONFIGURATIONS:
    #   
    #   Spacelift:
    #   provider: "<your-org>.app.spacelift.io"
    #   audience: "<your-org>.app.spacelift.io"
    #   subject: "space:SPACE_ID:stack:STACK_ID:*"
    #   
    #   GitHub Actions:
    #   provider: "token.actions.githubusercontent.com"
    #   audience: "sts.amazonaws.com"
    #   subject: "repo:ORG/REPO:environment:ENV" (legacy) or "repo:ORG@ORG_ID/REPO@REPO_ID:environment:ENV" (repos created after 2026-07-15)
    #   
    #   GitLab CI:
    #   provider: "gitlab.com"
    #   audience: "https://gitlab.com"
    #   subject: "project_path:GROUP/PROJECT:ref_type:branch:ref:main"
    #   
    #   Terraform Cloud:
    #   provider: "app.terraform.io"
    #   audience: "aws.workload.identity"
    #   subject: "organization:ORG:project:PROJ:workspace:WORKSPACE:run_phase:*"
    #   
    #   See inline comments below for complete subject format examples.
    # 
    # DEPLOYMENT:
    #   - Created in main region only (IAM is global)
    #   - Deployed to all accounts matching baseline scope
    #   - Immediately available for CI/CD authentication after creation
    #   - Update subject claims by modifying baseline and rerunning pipeline
    # 
    # TROUBLESHOOTING:
    #   If CI/CD platform can't assume role:
    #   ✓ Verify OIDC provider URL exactly matches JWT issuer claim
    #   ✓ Check subject claims match actual CI/CD job metadata
    #   ✓ Confirm role trust policy includes correct OIDC provider ARN
    #   ✓ Verify audience claim matches expected value
    #   ✓ Review CI/CD platform logs for specific error messages
    #   ✓ Check CloudTrail for failed AssumeRoleWithWebIdentity attempts
    #   ✓ Test with broader subject wildcard, then narrow down
    #   ✓ Validate OIDC thumbprint matches provider's certificate
    # 
    # BENEFITS OVER ACCESS KEYS:
    #   ✓ No long-lived credentials to rotate, manage, or accidentally leak
    #   ✓ Automatic credential expiration (max session duration)
    #   ✓ Granular control per CI/CD job, branch, or environment
    #   ✓ Easier to audit (role assumption events in CloudTrail)
    #   ✓ No credential storage in CI/CD platform configuration
    #   ✓ Supports just-in-time access (credentials only exist during job)
    #   ✓ Eliminates credential rotation burden
    # -----------------------------------------------------------------------------------------------------------------
    {
      file_name     = "oidc_spacelift"
      template_name = "openid_connect"
      openid_connect_inputs = {
        provider                  = "nuvibit.app.spacelift.io"
        audience                  = "nuvibit.app.spacelift.io"
        role_name                 = "ntc-oidc-spacelift-role"
        role_path                 = "/"
        role_max_session_in_hours = 1
        permission_boundary_arn   = ""
        permission_policy_arn     = "arn:${local.current_partition}:iam::aws:policy/AdministratorAccess"
        # make sure to define a subject which is limited to your scope (e.g. a generic subject could grant access to all terraform cloud users)
        # you can use dynamic values by referencing the injected baseline variables (e.g. var.current_account_name) - additional '$' escape is required
        # for additional flexibility use 'subject_list_encoded' which allows injecting more complex structures (e.g. grant permission to multiple pipelines in one account)
        # examples for common openid_connect subjects
        # terraform cloud = "organization:ORG_NAME:project:PROJECT_NAME:workspace:WORKSPACE_NAME:run_phase:RUN_PHASE"
        # spacelift       = "space:SPACE_ID:stack:STACK_ID:run_type:RUN_TYPE:scope:RUN_PHASE"
        # gitlab          = "project_path:GROUP_NAME/PROJECT_NAME:ref_type:branch:ref:main"
        # github          = "repo:ORG_NAME/REPO_NAME:environment:prod" (legacy, repos created before 2026-07-15)
        # github          = "repo:ORG_NAME@ORG_ID/REPO_NAME@REPO_ID:environment:prod" (immutable, repos created after 2026-07-15)
        # jenkins         = "job:JOB_NAME/master"

        # subjects are defined in 'local.spacelift_oidc_subjects_encoded' (top of this file)
        # admin role only for token scope 'write', so code of unreviewed branches (proposed runs) cannot assume it,
        # even when it requests this role directly with the run's oidc token
        subject_list_encoded = local.spacelift_oidc_subjects_encoded["write"]
        # read-only role for proposed runs (plans of unreviewed branches have spacelift token scope 'read')
        # the role is selected by a spacelift hook based on the token scope (see spacelift-administration)
        additional_roles = [
          {
            role_name                 = "ntc-oidc-spacelift-plan-role"
            role_path                 = "/"
            role_max_session_in_hours = 1
            permission_boundary_arn   = ""
            permission_policy_arn     = "arn:${local.current_partition}:iam::aws:policy/ReadOnlyAccess"
            subject_list_encoded      = local.spacelift_oidc_subjects_encoded["read"]
          }
        ]
      }
    },
    {
      file_name     = "oidc_github"
      template_name = "openid_connect"
      openid_connect_inputs = {
        provider                  = "token.actions.githubusercontent.com"
        audience                  = "sts.amazonaws.com"
        role_name                 = "ntc-oidc-github-role"
        role_path                 = "/"
        role_max_session_in_hours = 1
        permission_boundary_arn   = ""
        permission_policy_arn     = "arn:${local.current_partition}:iam::aws:policy/AdministratorAccess"
        # github uses immutable subject claims for repositories created after 2026-07-15: 'repo:<org>@<org_id>/<repo>@<repo_id>:<context>'
        # keep the legacy subject for repositories created before that date
        # org id: gh api /orgs/nuvibit-c2 --jq .id
        # https://github.blog/changelog/2026-04-23-immutable-subject-claims-for-github-actions-oidc-tokens/
        # only allow workflows running on the main branch (workflow_dispatch can be started on any branch)
        subject_list = [
          "repo:nuvibit-c2/$${var.current_account_name}:ref:refs/heads/main",
          "repo:nuvibit-c2@216485515/$${var.current_account_name}@*:ref:refs/heads/main",
        ]
      }
    },
    # -----------------------------------------------------------------------------------------------------------------
    # TEMPLATE 4: AWS Config - Compliance and Configuration Monitoring
    # -----------------------------------------------------------------------------------------------------------------
    # PURPOSE: Enable AWS Config for continuous compliance monitoring and resource tracking
    # 
    # WHAT IT DOES:
    #   - Creates AWS Config recorder in each enabled region
    #   - Records configuration changes for all supported resource types
    #   - Delivers configuration snapshots and change logs to S3
    #   - Enables baseline for compliance rules and conformance packs
    #   - Provides configuration history and relationship tracking
    # 
    # USE CASES:
    #   ✓ Track who changed what and when (configuration history)
    #   ✓ Enforce compliance rules (CIS benchmarks, PCI-DSS, HIPAA)
    #   ✓ Detect security misconfigurations automatically
    #   ✓ Audit resource relationships and dependencies
    #   ✓ Support incident investigation with configuration timeline
    #   ✓ Enable AWS Security Hub (requires Config)
    #   ✓ Demonstrate compliance for audits and certifications
    # 
    # WHAT IS AWS CONFIG?
    #   AWS Config continuously monitors and records AWS resource configurations.
    #   It provides:
    #   - Configuration history: See resource state at any point in time
    #   - Change tracking: Alerts when resources are modified
    #   - Compliance rules: Automated checks against best practices
    #   - Relationship mapping: Understand resource dependencies
    #   - Snapshot delivery: Regular configuration backups
    # 
    # TEMPLATE TYPE: aws_config
    #   Creates complete AWS Config setup:
    #   - Config recorder: Records resource configurations
    #   - Delivery channel: Sends config data to S3
    #   - IAM role: Grants Config permissions to read resources
    #   - Multi-region: Deploys recorder in each baseline region
    # 
    # CONFIGURATION:
    #   config_log_archive_bucket_arn: S3 bucket for config logs
    #     - Centralized bucket for all accounts' Config data
    #     - Typically in dedicated log archive account
    #     - Retrieved from 'ntc-parameters' (log-archive module outputs)
    #     - Enables organization-wide configuration analysis
    #   
    #   config_log_archive_kms_key_arn: KMS key for encryption
    #     - Encrypts Config data at rest in S3
    #     - Shared KMS key from log archive account
    #     - Config needs permission to use this key
    #   
    #   config_recorder_name: ntc-config-recorder
    #     - Name of Config recorder (one per region)
    #     - Consistent naming across accounts
    #   
    #   config_delivery_channel_name: ntc-config-delivery
    #     - Name of delivery channel to S3
    #     - Determines how often snapshots are sent
    #   
    #   config_delivery_frequency: One_Hour
    #     - How often config snapshots are sent to S3
    #     - Options: One_Hour, Three_Hours, Six_Hours, Twelve_Hours, TwentyFour_Hours
    #     - More frequent = higher cost but faster compliance detection
    #   
    #   config_security_main_region: (optional)
    #     - Override main region for global resources (IAM, etc.)
    #     - Use when security tooling has different main region than accounts
    #     - This is necessary if Security Hub uses a different main region (e.g. SecurityHub eu-central-1, everything else eu-central-2)
    #     - Leave empty to use baseline's main_region
    # 
    # WHAT GETS RECORDED:
    #   AWS Config records ALL supported resource types by default:
    #   - EC2 instances, security groups, volumes, AMIs
    #   - VPCs, subnets, route tables, NACLs
    #   - IAM users, roles, policies, groups
    #   - S3 buckets and bucket policies
    #   - RDS databases, snapshots, parameter groups
    #   - Lambda functions, layers, aliases
    #   - And 200+ other resource types
    #   
    #   Global resources (IAM) recorded only in main region to avoid duplication
    # 
    # MULTI-REGION DEPLOYMENT:
    #   - Config recorder created in EACH baseline region
    #   - All regions send data to same central S3 bucket
    #   - Global resources (IAM) recorded only in main region
    #   - Regional resources recorded in their respective regions
    # 
    # INTEGRATION WITH SECURITY HUB:
    #   AWS Config is REQUIRED for Security Hub compliance checks:
    #   - Security Hub uses Config data for findings
    #   - Many Security Hub standards are Config rules
    #   - Must enable Config before enabling Security Hub
    # 
    # COST CONSIDERATIONS:
    #   AWS Config pricing (as of 2024):
    #   - Configuration items: $0.003 per item recorded
    #   - Typical account: 50-200 items per day = $5-60/month
    #   - Rules: Additional $0.001 per evaluation (added separately)
    #   - S3 storage: Adds to central log archive costs
    #   
    #   Cost optimization:
    #   ✓ Use longer delivery frequency (TwentyFour_Hours vs One_Hour)
    #   ✓ Exclude resource types you don't need (advanced)
    #   ✓ Enable lifecycle policies on S3 bucket to archive old data
    # 
    # SECURITY BENEFITS:
    #   ✓ Detect publicly accessible S3 buckets or databases
    #   ✓ Identify overly permissive security groups
    #   ✓ Track IAM policy changes and privilege escalations
    #   ✓ Monitor encryption status of resources
    #   ✓ Verify MFA enabled on root accounts
    #   ✓ Alert on unauthorized configuration changes
    # 
    # COMPLIANCE USE CASES:
    #   CIS AWS Foundations Benchmark:
    #   - Requires Config for many checks (password policy, MFA, etc.)
    #   
    #   PCI-DSS:
    #   - Config provides audit trail of changes
    #   - Proves security controls are maintained
    #   
    #   HIPAA:
    #   - Config tracks encryption and access control changes
    #   - Demonstrates continuous monitoring
    # 
    # PREREQUISITE:
    #   ⚠️  Log archive account must have Config bucket deployed
    #   ⚠️  Bucket policy must allow cross-account PutObject from all member accounts
    #   ⚠️  KMS key policy must allow Config service to encrypt data
    #   ⚠️  NTC Log Archive module handles these prerequisites automatically
    # 
    # BEST PRACTICES:
    #   ✓ Enable Config in ALL accounts and regions
    #   ✓ Use centralized S3 bucket for all Config data
    #   ✓ Enable encryption with KMS for sensitive data
    #   ✓ Add Config rules after recorder is established (separate step)
    #   ✓ Integrate with Security Hub for unified compliance view
    # 
    # NEXT STEPS AFTER CONFIG:
    #   1. Deploy AWS Config Rules for specific compliance checks
    #   2. Create Conformance Packs for compliance frameworks
    #   3. Enable AWS Security Hub with Config integration
    #   4. Set up aggregator for multi-account Config view
    #   5. Create dashboards for compliance metrics
    # -----------------------------------------------------------------------------------------------------------------
    {
      file_name     = "aws_config"
      template_name = "aws_config"
      aws_config_inputs = {
        config_log_archive_bucket_arn  = local.ntc_parameters["log-archive"]["log_bucket_arns"]["aws_config"]
        config_log_archive_kms_key_arn = local.ntc_parameters["log-archive"]["log_bucket_kms_key_arns"]["aws_config"]
        # optional inputs
        config_recorder_name         = "ntc-config-recorder"
        config_delivery_channel_name = "ntc-config-delivery"
        config_delivery_frequency    = "One_Hour"
        # (optional) override account baseline main region with main region of security tooling
        # this is necessary when security tooling uses a different main region
        # omit to use the main region of the account baseline
        config_security_main_region = ""

        # (optional) advanced recording mode configuration - by default all supported resource types are recorded in continuous mode
        config_recording_mode = {
          frequency = "CONTINUOUS"
        }
      }
    },
    # -----------------------------------------------------------------------------------------------------------------
    # TEMPLATE 5: Terraform State Backend - Secure Remote State Storage
    # -----------------------------------------------------------------------------------------------------------------
    # PURPOSE: Create dedicated Terraform/OpenTofu state backend infrastructure in each account
    # 
    # WHAT IT DOES:
    #   - Creates S3 bucket for storing Terraform/OpenTofu state files
    #   - Creates KMS CMK for state file encryption
    #   - Configures S3 bucket with security best practices (versioning, encryption, logging)
    #   - Sets up state locking mechanism (S3 native)
    #   - Grants access to CI/CD roles and administrators via IAM policies
    # 
    # USE CASES:
    #   ✓ Store Terraform state for workload deployments in each account
    #   ✓ Enable team collaboration on infrastructure code
    #   ✓ Prevent concurrent state modifications with locking
    #   ✓ Maintain state file history with versioning
    #   ✓ Secure sensitive data in state with encryption
    #   ✓ Control access to state via IAM roles
    # 
    # WHAT IS TERRAFORM STATE BACKEND?
    #   Terraform state files track the mapping between your Terraform configuration
    #   and real-world resources. Remote backends provide:
    #   - Centralized state storage: Team members access same state
    #   - State locking: Prevent simultaneous modifications
    #   - Encryption at rest: Protect sensitive data in state
    #   - Versioning: Recover from mistakes or corruption
    #   - Access control: Limit who can read/write state
    # 
    # TEMPLATE TYPE: tfstate_backend
    #   Creates complete backend infrastructure:
    #   - S3 bucket: State file storage with versioning
    #   - KMS key: Customer managed key for encryption
    #   - Bucket policy: Least privilege access control
    #   - KMS key policy: Encryption/decryption permissions
    # 
    # CONFIGURATION:
    #   s3_bucket_name: Name of the S3 bucket
    #     - Must be globally unique across ALL AWS accounts
    #     - Use account name prefix for uniqueness: "$${var.current_account_name}-tfstate"
    #     - var.current_account_name is automatically injected by Account Factory
    #     - Example: "aws-c2-prod-app-tfstate"
    #     - ⚠️  Cannot be changed after creation without manual migration
    #   
    #   s3_bucket_force_destroy: Allow bucket deletion with content
    #     - true: Allows destroying bucket even if it contains state files
    #     - false: Prevents accidental deletion (RECOMMENDED for production)
    #     - ⚠️  WARNING: true will DELETE ALL STATE FILES when bucket is destroyed
    #     - Use true for: Development, testing, temporary accounts
    #     - Use false for: Production, long-lived accounts
    #     - Consider impact: Lost state = unable to manage existing infrastructure
    #   
    #   access_rules: Define who can access the state backend
    #     - List of access rules, each granting permissions to specific roles
    #     - Multiple rules for different access patterns (CI/CD, admins, developers)
    #     - Supports prefix-based access for state file isolation
    # 
    # ACCESS RULES CONFIGURATION:
    #   Each access rule defines:
    #   
    #   name: Descriptive name for the access rule
    #     - Used for documentation and policy statement IDs
    #     - Example: "CI/CD Pipeline Access", "Administrator Access"
    #   
    #   description: Human-readable explanation
    #     - What this rule grants and why
    #     - Helpful for future maintainers
    #   
    #   role_arns: List of IAM role ARNs to grant access
    #     - Fully qualified role ARNs (including account ID)
    #     - Supports wildcards for SSO roles: "AWSReservedSSO_*"
    #     - Use injected variables for dynamic ARNs:
    #       • $${var.current_account_id}: Current account ID
    #       • $${var.aws_partition}: AWS partition (aws, aws-cn, aws-us-gov)
    #     
    #     Common role patterns:
    #     • OIDC CI/CD role: "arn:$${var.aws_partition}:iam::ACCOUNT_ID:role/ntc-oidc-cicd-role"
    #     • SSO admin role: "arn:$${var.aws_partition}:iam::ACCOUNT_ID:role/aws-reserved/sso.amazonaws.com/*/AWSReservedSSO_AdministratorAccess_*"
    #     • Cross-account role: "arn:$${var.aws_partition}:iam::OTHER_ACCOUNT_ID:role/role-name"
    #   
    #   allowed_prefixes: Restrict access to specific state file paths
    #     - ["*"]: Full access to all state files (typical for admins)
    #     - ["env:/prod/*"]: Access only to production workspace states
    #     - ["app1/*", "app2/*"]: Access only to specific application states
    #     - Use for: Multi-tenant scenarios, team isolation, environment separation
    #   
    #   access_level: What the roles are allowed to do with the state (default: "read_write")
    #     - "read_write": Read and write state files (terraform plan AND apply)
    #     - "read_only": Read state files (terraform plan only)
    #       • S3 native locking ('use_lockfile') writes '<key>.tflock' during plan, so read-only roles
    #         can create/delete lock files (granted by the bucket policy, no IAM permissions required)
    #       • The KMS key policy only allows encrypting '.tflock' objects, so state files cannot be written
    #         even if the role has broader IAM permissions (e.g. AdministratorAccess)
    #       • Deleting state files is explicitly denied in the bucket policy
    #       • ⚠️  "read_only" protects the state file, it is NOT a permission boundary for the account:
    #         terraform creates resources with the role's own IAM permissions and only writes state
    #         periodically during apply. A role with write permissions (e.g. AdministratorAccess) can
    #         still create resources before the apply fails on the state write, leaving them unmanaged
    #         (local 'errored.tfstate', import or manual cleanup required)
    #       • Pair "read_only" with a read-only IAM permission set (e.g. ReadOnlyAccess) so an apply
    #         fails on the first API call. Use SCPs or permission boundaries for hard account limits
    #     - Use "read_only" for: Operators, auditors, pull request reviewers
    # 
    # EXAMPLE ACCESS PATTERNS:
    #   
    #   Pattern 1: CI/CD and Administrators (Most Common)
    #   ```hcl
    #   access_rules = [
    #     {
    #       name        = "Full Backend Access"
    #       description = "CI/CD pipelines and administrators"
    #       role_arns = [
    #         "arn:$${var.aws_partition}:iam::$${var.current_account_id}:role/ntc-oidc-spacelift-role",
    #         "arn:$${var.aws_partition}:iam::$${var.current_account_id}:role/aws-reserved/sso.amazonaws.com/*/AWSReservedSSO_AdministratorAccess_*",
    #       ]
    #       allowed_prefixes = ["*"]
    #     }
    #   ]
    #   ```
    #   
    #   Pattern 2: Separate CI/CD and Admin Access
    #   ```hcl
    #   access_rules = [
    #     {
    #       name        = "CI/CD Pipeline Access"
    #       description = "Automated deployments via OIDC"
    #       role_arns   = ["arn:$${var.aws_partition}:iam::$${var.current_account_id}:role/ntc-oidc-github-role"]
    #       allowed_prefixes = ["*"]
    #     },
    #     {
    #       name        = "Administrator Access"
    #       description = "SSO administrators for manual operations"
    #       role_arns   = ["arn:$${var.aws_partition}:iam::$${var.current_account_id}:role/aws-reserved/sso.amazonaws.com/*/AWSReservedSSO_*"]
    #       allowed_prefixes = ["*"]
    #     }
    #   ]
    #   ```
    #   
    #   Pattern 3: Plan-Only Access for Operators
    #   ```hcl
    #   access_rules = [
    #     {
    #       name        = "Full Backend Access"
    #       description = "CI/CD pipelines apply changes"
    #       role_arns   = ["arn:$${var.aws_partition}:iam::$${var.current_account_id}:role/ntc-oidc-github-role"]
    #     },
    #     {
    #       name         = "Operator Plan Access"
    #       description  = "SSO operators can run terraform plan but not apply"
    #       role_arns    = ["arn:$${var.aws_partition}:iam::$${var.current_account_id}:role/aws-reserved/sso.amazonaws.com/*/AWSReservedSSO_OperatorAccess_*"]
    #       access_level = "read_only"
    #     }
    #   ]
    #   ```
    #   
    #   Pattern 4: Environment-Based Isolation
    #   ```hcl
    #   access_rules = [
    #     {
    #       name        = "Production Deployments"
    #       description = "Production CI/CD pipeline only"
    #       role_arns   = ["arn:$${var.aws_partition}:iam::$${var.current_account_id}:role/prod-deployment-role"]
    #       allowed_prefixes = ["env:/prod/*"]
    #     },
    #     {
    #       name        = "Development Deployments"
    #       description = "Development team access"
    #       role_arns   = ["arn:$${var.aws_partition}:iam::$${var.current_account_id}:role/dev-team-role"]
    #       allowed_prefixes = ["env:/dev/*", "env:/test/*"]
    #     }
    #   ]
    #   ```
    # 
    # SECURITY FEATURES (AUTOMATIC):
    #   ✓ S3 Bucket Encryption: KMS CMK with automatic rotation
    #   ✓ S3 Versioning: Protect against accidental state corruption
    #   ✓ S3 Public Access Block: Prevent public exposure of state
    #   ✓ TLS Enforcement: Deny unencrypted (HTTP) requests
    #   ✓ KMS Key Policy: Least privilege access to encryption key
    #   ✓ Bucket Policy: IAM-based access control per role
    #   ✓ State Locking: Prevent concurrent modifications
    # 
    # TERRAFORM BACKEND CONFIGURATION:
    #   After backend is created, configure Terraform to use it:
    #   
    #   For S3 native locking (Terraform/OpenTofu 1.10.0+):
    #   ```hcl
    #   terraform {
    #     backend "s3" {
    #       bucket         = "ACCOUNT_NAME-tfstate"
    #       key            = "path/to/state.tfstate"
    #       region         = "eu-central-1"
    #       encrypt        = true
    #       kms_key_id     = "arn:$${var.aws_partition}:kms:REGION:ACCOUNT_ID:key/KEY_ID"
    #       use_lockfile   = true  # S3 native locking
    #     }
    #   }
    #   ```
    # 
    # MULTI-REGION DEPLOYMENT:
    #   - s3_regional_buckets = true: one state bucket + KMS key per baseline region (used here)
    #   - s3_regional_buckets = false: backend created in MAIN region only, all regions use the same bucket
    #   - Use different state file paths per region: "region/REGION/terraform.tfstate"
    # 
    # BEST PRACTICES:
    #   ✓ Use account name prefix for globally unique bucket names
    #   ✓ Set force_destroy = false in production (prevent accidental deletion)
    #   ✓ Use S3 native locking for new deployments (simpler, cheaper)
    #   ✓ Grant access via IAM roles, not IAM users
    #   ✓ Use separate state files for different environments (env:/prod/, env:/dev/)
    #   ✓ Regularly review access rules and remove unused roles
    #   ✓ Use state file prefixes for multi-tenant scenarios
    # 
    # MIGRATION CONSIDERATIONS:
    #   Moving to remote backend from local state:
    #   1. Create backend via this baseline template
    #   2. Add backend configuration to Terraform
    #   3. Run 'terraform init -migrate-state'
    #   4. Verify state migration successful
    #   5. Delete local state file (terraform.tfstate)
    # 
    # TROUBLESHOOTING:
    #   If Terraform can't access backend:
    #   ✓ Verify IAM role is in 'access_rules' list
    #   ✓ Check KMS key policy allows role to decrypt
    #   ✓ Confirm bucket policy allows s3:GetObject/PutObject
    #   ✓ Validate state file path matches backend config
    #   ✓ Review CloudTrail for AccessDenied events
    #   ✓ Ensure state locking mechanism matches backend config
    # 
    # BENEFITS:
    #   ✓ Team collaboration: Everyone uses same state
    #   ✓ Prevents conflicts: State locking avoids concurrent modifications
    #   ✓ Disaster recovery: Versioned state enables rollback
    #   ✓ Security: Encrypted state protects sensitive data (passwords, keys)
    #   ✓ Access control: IAM policies restrict who can read/write state
    #   ✓ Auditability: CloudTrail logs all state access
    #   ✓ Automation: CI/CD pipelines can safely manage infrastructure
    # 
    # ⚠️  CRITICAL WARNINGS:
    #   • State files contain sensitive data (passwords, keys, secrets)
    #   • force_destroy = true will DELETE ALL STATE FILES when bucket destroyed
    #   • Lost state = unable to manage existing infrastructure via Terraform (import required)
    #   • Always backup state before major changes
    #   • Never commit state files to version control
    #   • Restrict access to state backend to necessary roles only
    # -----------------------------------------------------------------------------------------------------------------
    {
      file_name     = "tfstate_backend"
      template_name = "tfstate_backend"
      tfstate_backend_inputs = {
        # -----------------------------------------------------------------------------------------------------------------
        # S3 Bucket Configuration
        # -----------------------------------------------------------------------------------------------------------------
        s3_bucket_name        = "tfstate" # ⚠️  Must be globally unique or set 's3_regional_namespace' to true
        s3_regional_namespace = true      # bucket name with regional namespace enabled will be: <state_bucket_name>-<account_id>-<region>-an
        s3_regional_buckets   = true      # Set to true to create separate state buckets per baseline region
        # ⚠️  WARNING: Updating 's3_regional_namespace' or 's3_regional_buckets' after creation will recreate the bucket and can lead to state loss

        # -----------------------------------------------------------------------------------------------------------------
        # Force Destroy - DANGER ZONE
        # -----------------------------------------------------------------------------------------------------------------
        # ⚠️  WARNING: true will DELETE ALL STATE FILES when bucket is destroyed!
        # Use true for: Testing, development, temporary accounts
        # Use false for: Production, critical infrastructure, long-lived accounts
        # -----------------------------------------------------------------------------------------------------------------
        s3_bucket_force_destroy = true # NOTE: set to false for production!

        # -----------------------------------------------------------------------------------------------------------------
        # AWS Backup - Back Up the State Bucket(s)
        # -----------------------------------------------------------------------------------------------------------------
        # Optional: Requires the 'backup' template in the same account. When enabled:
        #   - the state bucket(s) get the 'backup_tags' (keys must match 'tag_key_to_enable_backup' and
        #     'tag_key_to_define_backup_scope' in aws-c2-backup, scope is set explicitly to 'local-and-central')
        #   - the kms key policy allows the backup roles to use the key, since it does not delegate access to IAM policies
        #     (kms access is limited to calls through S3 in the bucket region)
        #       - operator: kms:Decrypt, kms:DescribeKey (backup)
        #       - restorer: kms:Decrypt, kms:DescribeKey, kms:GenerateDataKey (restore, can overwrite state)
        # Role names must match 'member_account_backup_role_name' in aws-c2-backup.
        # -----------------------------------------------------------------------------------------------------------------
        backup_support_enabled = true
        backup_tags = {
          "ntc:backup"       = "true"
          "ntc:backup-scope" = "local-and-central"
        }
        backup_operator_iam_role_name = "ntc-local-backup-operator-role"
        backup_restorer_iam_role_name = "ntc-local-backup-restorer-role"

        # -----------------------------------------------------------------------------------------------------------------
        # Access Rules - Grant Backend Access to Roles
        # -----------------------------------------------------------------------------------------------------------------
        # Define who can read/write Terraform state
        # Supports multiple rules for different access patterns
        # -----------------------------------------------------------------------------------------------------------------
        access_rules = [
          {
            name        = "TFstate Backend Access"
            description = "Grant access to the tfstate backend S3 bucket and KMS key"
            role_arns = [
              # Grant access to OIDC IAM role (CI/CD pipelines)
              "arn:$${var.aws_partition}:iam::$${var.current_account_id}:role/ntc-oidc-github-role",
              # Grant access to SSO Admin users (manual operations)
              "arn:$${var.aws_partition}:iam::$${var.current_account_id}:role/aws-reserved/sso.amazonaws.com/*/AWSReservedSSO_AdministratorAccess_*",
            ]
            # Grant access to all state files (use specific prefixes for isolation)
            allowed_prefixes = ["*"]
            # "read_write" (default) allows terraform plan and apply
            access_level = "read_write"
          },
          {
            name        = "TFstate Backend Plan Access"
            description = "Grant read-only access to the tfstate backend (terraform plan)"
            role_arns = [
              # Grant plan access to SSO read-only users (review changes without being able to apply them)
              "arn:$${var.aws_partition}:iam::$${var.current_account_id}:role/aws-reserved/sso.amazonaws.com/*/AWSReservedSSO_SupportUser+ReadOnlyAccess_*",
            ]
            allowed_prefixes = ["*"]
            # "read_only" allows terraform plan (read state and manage '.tflock' lock files only)
            # it does not restrict IAM permissions: combine it with a read-only permission set
            access_level = "read_only"
          }
        ]
      }
    },
    # -----------------------------------------------------------------------------------------------------------------
    # TEMPLATE 6: AWS Backup - Local Vault per Baseline Region
    # -----------------------------------------------------------------------------------------------------------------
    # PURPOSE: Create a local AWS Backup vault (with its own KMS key) in every baseline region, ready to
    # back up resources locally and copy recovery points to a central backup account
    #
    # WHAT IT DOES:
    #   - Creates one AWS Backup vault + KMS key per region in 'baseline_regions' (always, no override)
    #   - Creates an OPERATOR role (scheduled backups + copy-to-central) and a separate RESTORER role
    #     (restores only), kept apart for least privilege
    #   - Opts this account/region into the AWS Backup resource types the central backup policy expects
    #
    # USE CASES:
    #   ✓ Local, in-account recovery points for fast restores without cross-account dependencies
    #   ✓ Copy source for terraform-aws-ntc-backup's central backup plan, which targets this vault by
    #     name (target_backup_vault_name = "<vault_prefix_name>-<region>") to pull recovery points out
    #   ✓ Least-privilege separation between the always-on backup schedule and rarely-used restores
    #   ✓ Disaster-recovery restore path back from the central backup account into this account
    #
    # CONFIGURATION:
    #   backup_operator_iam_role_name
    #     - Assumed by AWS Backup for scheduled backups and the copy-to-central job
    #     - Configurable, if overridden, also update "member_account_backup_role_name" on the
    #       central backup account, or cross-account copy fails with AccessDenied
    #
    #   backup_restorer_iam_role_name
    #     - Assumed by AWS Backup only for restores, so a compromised/misused operator role can never
    #       trigger one - purely local, nothing on the central side references this role's name
    #
    #   malware_scan_scanner_iam_role_name
    #     - Assumed by GuardDuty (not AWS Backup) to read a recovery point's data during a malware scan -
    #       separate from backup_operator_iam_role_name, which can only START a scan, not read the data
    #     - Trusted exclusively by malware-protection.guardduty.amazonaws.com - purely local, nothing on
    #       the central side references this role's name
    #
    #   vault_prefix_name: ntc-local-backup-vault
    #     - Prefix of the vault name - the region is always appended ("<vault_prefix_name>-<region>")
    #     - ⚠️  terraform-aws-ntc-backup's backup plan hardcodes this exact prefix as its copy source
    #       (target_backup_vault_name) - changing it here requires updating that central module too
    #
    #   kms_deletion_window_in_days / kms_key_rotation_enabled
    #     - Standard KMS CMK settings for the vault's encryption key, one per region
    #
    #   kms_key_owners: (optional) additional admin principals for the vault's KMS key. Wildcard SSO role ARNs are supported.
    #
    #   resource_types: which AWS services this account opts into for AWS Backup
    #     - Must use the SAME vocabulary as terraform-aws-ntc-backup's backup_definitions[].resource_types
    #     - The central backup policy only backs up a resource type here if this account's region settings
    #       also opted into it
    #     - Allowed values: "EC2", "EBS", "RDS", "Aurora",
    #       "Neptune", "DocumentDB", "DynamoDB", "EFS", "S3", "FSx", "CloudFormation", "Redshift",
    #       "Redshift Serverless", "SAP HANA on Amazon EC2", "Storage Gateway", "Timestream", "EKS"
    #
    #   central_backup_account_id: account-level trust (root), not scoped to a specific role
    #     - Required for backups of not fully managed resource-types (RDS, EC2, EBS, ...) and to enable the reverse restore-copy path from the central backup account
    #     - Only leave empty for an account that never participates in central backup at all
    #
    #   vault_lock_config: (optional) WORM compliance lock, disabled by default
    #     enabled: false
    #       - Set true to apply an aws_backup_vault_lock_configuration to every regional vault
    #       - ⚠️  AWS itself makes the lock permanent after 'changeable_for_days' - no Terraform operation
    #         can delete or loosen it after that point, so do not enable this in throwaway/test accounts
    #
    #     min_retention_days: 7
    #       - Shortest retention any backup/copy job's lifecycle may specify - jobs requesting less fail
    #       - Lowest value AWS actually accepts is 1 (the API rejects 0 - omitting the lock entirely is
    #         the only way to have no minimum)
    #
    #     max_retention_days: 30
    #       - Longest retention any backup/copy job's lifecycle may specify - jobs requesting more fail
    #       - Must be >= min_retention_days (enforced by this module's validation block)
    #
    #     changeable_for_days: 30
    #       - Grace period after which the lock (and its min/max bounds) becomes permanent and immutable,
    #         even to the account root user - AWS requires at least 3 days here
    #
    #   region_overrides: (optional) per-region override of aws_backup_region_settings - AWS Backup
    #     rejects a resource type it doesn't recognize in a given region outright. No entry for a region =
    #     module defaults apply unchanged. Keyed by region (e.g. "eu-central-1"), each value an object
    #     with two optional list(string) properties below, each REPLACING (not adding to) its respective
    #     module default entirely when set - repeat every type the region should still have. Both map
    #     directly to the two aws_backup_region_settings arguments of the same name, see:
    #     https://registry.terraform.io/providers/hashicorp/aws/latest/docs/resources/backup_region_settings
    #       - resource_types_opt_in_preference: whether AWS Backup recognizes/backs up a type in this
    #         region AT ALL.
    #       - resource_type_management_preference: whether AWS Backup uses ADVANCED/full-management
    #         features for a type - only a couple of types support this at all, most entries above need
    #         nothing here.
    # -----------------------------------------------------------------------------------------------------------------
    {
      file_name     = "backup"
      template_name = "backup"
      backup_inputs = {
        vault_prefix_name                  = "ntc-local-backup-vault"
        backup_operator_iam_role_name      = "ntc-local-backup-operator-role"
        backup_restorer_iam_role_name      = "ntc-local-backup-restorer-role"
        malware_scan_scanner_iam_role_name = "ntc-local-backup-malware-scanner-role"
        kms_deletion_window_in_days        = 30
        kms_key_rotation_enabled           = true
        kms_key_owners                     = ["arn:$${var.aws_partition}:iam::$${var.current_account_id}:role/aws-reserved/sso.amazonaws.com/*/AWSReservedSSO_AdministratorAccess_*"]
        central_backup_account_id          = try(local.ntc_parameters["mgmt-account-factory"]["core_accounts"]["aws-c2-backup"], "")
        vault_lock_config = {
          enabled             = false # only activate if you want the local vault to have a lock config
          min_retention_days  = 7
          max_retention_days  = 30
          changeable_for_days = 30
        }
        # ⚠️  Each list must name EVERY resource type AWS Backup supports in that region, not just the ones
        # we care about. aws_backup_region_settings is a singleton: AWS always reports its full supported
        # set, and any type missing from the list here shows up as "-> null" on every plan and can never be
        # removed, because the API has no way to unset a type. Listing the complete set is what makes the
        # resource converge. A type AWS does NOT support in a region fails the apply outright, so the sets
        # differ per region (eu-central-2 has no DSQL, SAP HANA, Timestream or VirtualMachine).
        # Everything listed is opted IN - the module has no way to express an explicit opt-out.
        # Verify with: aws backup describe-region-settings --region <region>
        # Re-check when AWS adds a resource type to a region, otherwise the diff returns for that type.
        region_overrides = {
          "eu-central-1" = {
            resource_types_opt_in_preference = [
              "Aurora", "CloudFormation", "DocumentDB", "DSQL", "DynamoDB", "EBS", "EC2", "EFS", "EKS",
              "FSx", "Neptune", "RDS", "Redshift", "Redshift Serverless", "S3", "SAP HANA on Amazon EC2",
              "Storage Gateway", "Timestream", "VirtualMachine"
            ]
          }
          "eu-central-2" = {
            resource_types_opt_in_preference = [
              "Aurora", "CloudFormation", "DocumentDB", "DynamoDB", "EBS", "EC2", "EFS", "EKS", "FSx",
              "Neptune", "RDS", "Redshift", "Redshift Serverless", "S3", "Storage Gateway"
            ]
          }
          "us-east-1" = {
            resource_types_opt_in_preference = [
              "Aurora", "CloudFormation", "DocumentDB", "DSQL", "DynamoDB", "EBS", "EC2", "EFS", "EKS",
              "FSx", "Neptune", "RDS", "Redshift", "Redshift Serverless", "S3", "SAP HANA on Amazon EC2",
              "Storage Gateway", "Timestream", "VirtualMachine"
            ]
          }
        }
      }
    },
    # -----------------------------------------------------------------------------------------------------------------
    # TEMPLATE 7: Account Hardening - Account-Level Security Controls
    # -----------------------------------------------------------------------------------------------------------------
    # PURPOSE: Remediate common AWS Security Hub / Foundational Security Best Practices findings once per
    # account, so individual spoke accounts don't need to configure these settings manually
    #
    # WHAT IT DOES (each control individually switchable, all enabled by default):
    #   - ssm_document_public_sharing      Blocks public sharing of Systems Manager documents (SSM.7)
    #   - ssm_automation_log_destination   Sends SSM Automation script output to CloudWatch Logs (SSM.6)
    #   - ec2_imdsv2                       Sets IMDSv2 as the account default for new EC2 instances (EC2.8)
    #   - ebs_encryption_by_default        Encrypts newly created EBS volumes and snapshots (EC2.7)
    #   - ebs_snapshot_block_public_access Blocks public sharing of EBS snapshots (EC2.182)
    #   - iam_password_policy              Enforces a strong IAM account password policy (IAM.7/16/17)
    #   - s3_account_public_access_block   Blocks public access to S3 at the account level (S3.1)
    #
    # PER-ACCOUNT OVERRIDES:
    #   An account changes or disables individual controls through "customer_values" in account_list_*.json.
    #   The override is merged per control on top of the scope values below, so attributes left out keep the
    #   scope value:
    #
    #     "customer_values": {
    #       "account_baseline_overrides": {
    #         "account_hardening": {
    #           "ec2_imdsv2": { "enabled": false }
    #         }
    #       }
    #     }
    #
    # INPUTS: every control carries an "enabled" flag, shown below with the value set in this stack.
    # "enabled = false" removes the control from the baseline entirely - the resource is not rendered and
    # the setting is left untouched in the account, it is NOT reset to an AWS default.
    #
    # ⚠️  Four controls are DISABLED here because files/account_baseline_example.tf declares the same AWS
    # singletons: ec2_imdsv2, ebs_encryption_by_default, iam_password_policy and
    # s3_account_public_access_block. Two resources owning one setting overwrite each other on every run.
    # Their attribute values below are kept for reference only and have no effect while disabled, and a
    # per-account override for any of the four is inert. To move one back here, delete its resource from
    # account_baseline_example.tf in the same change.
    #
    #   ssm_document_public_sharing.enabled: true
    #     - Writes the SSM service setting /ssm/documents/console/public-sharing-permission per region
    #     - The value is fixed at "Disable", the only value which satisfies SSM.7 - there is no knob to
    #       allow public sharing, turn the control off instead to stop managing the setting
    #
    #   ssm_automation_log_destination.enabled: true
    #     - Writes the SSM service setting /ssm/automation/customer-script-log-destination per region
    #     - The value is fixed at "CloudWatch", the only value the SSM API accepts here. Sending
    #       automation output to S3 is configured per execution, not through this account-level setting
    #
    #   ec2_imdsv2: account-level default for new EC2 instances, per region. An instance can still
    #     override these at launch, and EC2.8 is evaluated per instance, so this makes NEW instances
    #     compliant without remediating existing ones.
    #     enabled: false  (owned by account_baseline_example.tf)
    #     http_tokens: "required"
    #       - "required" is IMDSv2-only and the value EC2.8 expects
    #       - Allowed values: "required", "optional", "no-preference"
    #     http_endpoint: "no-preference"
    #       - "no-preference" leaves the per-instance default untouched, which is what EC2.8 wants -
    #         "disabled" turns the metadata service off for new instances entirely
    #       - Allowed values: "enabled", "disabled", "no-preference"
    #     http_put_response_hop_limit: 1
    #       - 1 keeps IMDS credentials reachable only from the instance itself. A container on bridge
    #         networking is one extra hop, so 1 stops it reading the instance role - use ECS task roles
    #         or EKS Pod Identity/IRSA there rather than raising this account-wide
    #       - ⚠️  2 is LOOSER than leaving this alone: AWS already defaults new instances to 1, so setting
    #         2 raises the ceiling for every instance in the account. A workload which genuinely needs it
    #         should set it in its own launch template, where it is an auditable exception
    #       - -1 means no account-level preference (instances fall back to the AWS default of 1). 1 is
    #         pinned here instead so the value is explicit in aws ec2 get-instance-metadata-defaults
    #       - Allowed values: 1 to 64, or -1
    #     instance_metadata_tags: "no-preference"
    #       - Whether instance tags are exposed through IMDS by default
    #       - Allowed values: "enabled", "disabled", "no-preference"
    #
    #   ebs_encryption_by_default.enabled: false  (owned by account_baseline_example.tf)
    #     - Encrypts newly created EBS volumes and snapshots with the default EBS KMS key, per region
    #     - Does NOT encrypt volumes which already exist
    #
    #   ebs_snapshot_block_public_access: per region
    #     enabled: true
    #     state: "block-all-sharing"
    #       - "block-all-sharing" also revokes snapshots which are ALREADY shared publicly
    #       - "block-new-sharing" only prevents new public sharing and leaves existing ones in place
    #
    #   iam_password_policy: account-global (not per region). Applies to IAM users only and has no effect
    #     on identities federated through IAM Identity Center. The values below also satisfy Si001
    #     IT-Grundschutz 5.0 (chapter 4 - T7) and the CIS AWS Foundations Benchmark.
    #     enabled: false  (owned by account_baseline_example.tf)
    #     minimum_password_length: 18
    #       - 18 is the minimum requirement for privileged users
    #       - Allowed values: 6 to 128
    #     require_lowercase_characters / require_numbers / require_uppercase_characters / require_symbols: true
    #       - Character class requirements, all four needed for IAM.7
    #     allow_users_to_change_password: true
    #       - Lets an IAM user rotate their own password without an admin
    #     password_reuse_prevention: 24
    #       - ⚠️  IAM.16 requires EXACTLY 24 - a lower value still applies but fails the control
    #       - Allowed values: 1 to 24
    #     max_password_age: 90
    #       - ⚠️  IAM.17 requires 90 or less - a higher value still applies but fails the control
    #       - Allowed values: 1 to 1095 days
    #
    #   s3_account_public_access_block: account-global (not per region). Overrides any per-bucket public
    #     access setting in the account.
    #     enabled: false  (owned by account_baseline_example.tf)
    #     block_public_acls / block_public_policy / ignore_public_acls: true
    #     restrict_public_buckets: true
    #       - ⚠️  S3.1 requires ALL FOUR flags to be true - setting any of them false fails the control
    #
    #   SCOPE: wired into all three baseline scopes - "core-accounts", "workload-accounts-prod" and
    #   "workload-accounts-non-prod" (see baseline_terraform_files in ntc_account_factory.tf).
    # -----------------------------------------------------------------------------------------------------------------
    {
      file_name     = "account_hardening"
      template_name = "account_hardening"
      # Every control is spelled out at its module default, so the values this organization applies are
      # visible here instead of hidden behind optional() defaults. Change a value to move the whole scope,
      # or set "enabled = false" to drop a control from this baseline entirely.
      account_hardening_inputs = {
        ssm_document_public_sharing = {
          enabled = true
        }
        ssm_automation_log_destination = {
          enabled = true
        }
        # ⚠️  DISABLED - owned by files/account_baseline_example.tf instead. Enabling either of the four
        # controls below while that file still declares its resource makes two resources write the same
        # AWS setting, and they overwrite each other on every run. The values are kept for reference and
        # have no effect while "enabled = false" (a disabled control is not rendered into the baseline).
        ec2_imdsv2 = {
          enabled                     = false
          http_tokens                 = "required"
          http_endpoint               = "no-preference"
          http_put_response_hop_limit = 1
          instance_metadata_tags      = "no-preference"
        }
        ebs_encryption_by_default = {
          enabled = false
        }
        ebs_snapshot_block_public_access = {
          enabled = true
          state   = "block-all-sharing"
        }
        iam_password_policy = {
          enabled                        = false
          minimum_password_length        = 18
          require_lowercase_characters   = true
          require_numbers                = true
          require_uppercase_characters   = true
          require_symbols                = true
          allow_users_to_change_password = true
          password_reuse_prevention      = 24
          max_password_age               = 90
        }
        s3_account_public_access_block = {
          enabled                 = false
          block_public_acls       = true
          block_public_policy     = true
          ignore_public_acls      = true
          restrict_public_buckets = true
        }
      }
    },
  ]
}
