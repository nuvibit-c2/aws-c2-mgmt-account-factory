# ---------------------------------------------------------------------------------------------------------------------
# ¦ SPACELIFT PLAN ROLE - READ SECRET VALUES
# ---------------------------------------------------------------------------------------------------------------------
# ntc-oidc-spacelift-plan-role (oidc_spacelift template, ReadOnlyAccess) runs the plans of unreviewed branches.
# ReadOnlyAccess excludes secretsmanager:GetSecretValue, but refreshing aws_secretsmanager_secret_version (and reading
# data sources of secret values) needs it, so those plans fail.
#
# kms:Decrypt covers secrets under a customer managed key whose key policy delegates to IAM. It is limited to use
# through Secrets Manager (kms:ViaService), so the role cannot decrypt anything else directly. Secrets under the AWS
# managed key aws/secretsmanager need no KMS grant.
# The role is referenced by its resource address in the oidc_spacelift template (ntc-account-baseline-templates).
resource "aws_iam_role_policy" "ntc_spacelift_plan_read_secrets" {
  name = "ntc-spacelift-plan-read-secrets"
  role = aws_iam_role.ntc_oidc__nuvibit_app_spacelift_io__ntc_oidc_spacelift_plan_role.id

  policy = jsonencode({
    Version = "2012-10-17"
    Statement = [
      {
        Sid      = "AllowReadSecretValues"
        Effect   = "Allow"
        Action   = ["secretsmanager:GetSecretValue"]
        Resource = "arn:$${var.aws_partition}:secretsmanager:*:$${var.current_account_id}:secret:*"
      },
      {
        Sid      = "AllowDecryptThroughSecretsManager"
        Effect   = "Allow"
        Action   = ["kms:Decrypt"]
        Resource = "arn:$${var.aws_partition}:kms:*:$${var.current_account_id}:key/*"
        Condition = {
          StringLike = {
            "kms:ViaService" = "secretsmanager.*.amazonaws.com"
          }
        }
      }
    ]
  })
}
