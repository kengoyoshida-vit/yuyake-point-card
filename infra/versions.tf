terraform {
  required_version = "~> 1.17"

  required_providers {
    aws = {
      source  = "hashicorp/aws"
      version = "~> 6.0"
    }
  }

  # Partial configuration: pass the bucket etc. at init time.
  #   terraform init -backend-config=backend.hcl
  # See backend.hcl.example and README.md.
  backend "s3" {}
}
