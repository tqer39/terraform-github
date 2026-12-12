module "this" {
  source              = "../../../modules/repository"
  github_token        = var.github_token
  repository          = "terraform-vercel"
  owner               = "tqer39"
  default_branch      = "main"
  enable_owner_bypass = true
  topics              = ["terraform", "vercel"]
  description         = "Configure Vercel resources with Terraform."

  secret_scanning                 = true
  secret_scanning_push_protection = true
}
