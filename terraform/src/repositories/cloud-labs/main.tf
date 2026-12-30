module "this" {
  source       = "../../../modules/repository"
  github_token = var.github_token
  repository   = "cloud-labs"
  owner        = "tqer39"
  description  = "Hands-on cloud experiments with Terraform (AWS, Google Cloud)."
  visibility   = "public"

  secret_scanning                 = true
  secret_scanning_push_protection = true
}

import {
  to = module.this.github_repository.this[0]
  id = "cloud-labs"
}
