locals {
  ecr_repository_names = toset([
    "retail-store-sample-ui",
    "retail-store-sample-catalog",
    "retail-store-sample-cart",
    "retail-store-sample-orders",
    "retail-store-sample-checkout"
  ])
}

resource "aws_ecr_repository" "shopops" {
  for_each = local.ecr_repository_names

  name                 = each.value
  image_tag_mutability = "MUTABLE"

  image_scanning_configuration {
    scan_on_push = true
  }

  encryption_configuration {
    encryption_type = "AES256"
  }

  tags = module.tags.result
}

output "ecr_repository_urls" {
  description = "URLs of the ShopOps ECR repositories"

  value = {
    for name, repository in aws_ecr_repository.shopops :
    name => repository.repository_url
  }
}
