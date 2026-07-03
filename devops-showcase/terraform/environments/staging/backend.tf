terraform {
  backend "s3" {
    bucket         = "showcase-terraform-state"
    key            = "staging/us-east-1/terraform.tfstate"
    region         = "us-east-1"
    dynamodb_table = "showcase-terraform-locks"
    encrypt        = true
  }
}

# For a multi-region staging deployment, duplicate this environment directory per
# region (e.g. environments/staging-eu-west-1) with its own backend key and
# `aws_region`, reusing the same modules.
