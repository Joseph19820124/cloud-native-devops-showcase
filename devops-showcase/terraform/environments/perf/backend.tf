terraform {
  backend "s3" {
    bucket         = "showcase-terraform-state"
    key            = "perf/terraform.tfstate"
    region         = "us-east-1"
    dynamodb_table = "showcase-terraform-locks"
    encrypt        = true
  }
}
