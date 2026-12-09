# Only the secret container is managed here. The value (the contents of
# config/credentials/production.key) is set by hand so that it never ends up in
# the Terraform state:
#
#   aws secretsmanager put-secret-value \
#     --secret-id yuyake-app/rails-master-key \
#     --secret-string "$(cat config/credentials/production.key)"
resource "aws_secretsmanager_secret" "rails_master_key" {
  name                    = "${local.name}/rails-master-key"
  description             = "RAILS_MASTER_KEY (config/credentials/production.key)"
  recovery_window_in_days = 7
}
