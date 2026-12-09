provider "aws" {
  region  = var.aws_region
  profile = var.aws_profile

  # Guard against applying to the wrong AWS account (e.g. a personal account).
  allowed_account_ids = [var.aws_account_id]

  default_tags {
    tags = {
      Project   = var.project
      ManagedBy = "terraform"
    }
  }
}
