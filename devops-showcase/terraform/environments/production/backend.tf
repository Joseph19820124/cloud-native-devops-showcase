terraform {
  backend "s3" {
    bucket         = "showcase-terraform-state"
    key            = "production/us-east-1/terraform.tfstate"
    region         = "us-east-1"
    dynamodb_table = "showcase-terraform-locks"
    encrypt        = true
  }
}

# For multi-region disaster recovery, duplicate this environment directory per
# region (e.g. environments/production-us-west-2) with its own backend key and
# `aws_region`, reusing the same modules.
