terraform {
  backend "s3" {
    bucket         = "shopops-terraform-state-902451943028"
    key            = "shopops/eks/minimal/terraform.tfstate"
    region         = "us-east-1"
    encrypt        = true
    dynamodb_table = "shopops-terraform-locks"
  }
}
