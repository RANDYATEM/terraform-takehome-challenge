# Remote state, so a team shares one source of truth and cannot overwrite each other.
# Locking uses S3's native lock file (Terraform 1.10+), so no DynamoDB table is needed.
# The bucket and region are passed at init time: terraform init -backend-config=backend.hcl
terraform {
  backend "s3" {
    key          = "staging/terraform.tfstate"
    encrypt      = true
    use_lockfile = true
  }
}
