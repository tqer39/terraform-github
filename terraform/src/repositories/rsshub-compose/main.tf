module "this" {
  source              = "../../../modules/repository"
  github_token        = var.github_token
  repository          = "rsshub-compose"
  owner               = "tqer39"
  default_branch      = "main"
  enable_owner_bypass = true
  visibility          = "public"
  description         = "Docker Compose setup for self-hosted RSSHub"
}

# CI の App installation token は個人アカウントにリポジトリを作成できないため、先に作成したものを取り込む。
import {
  to = module.this.github_repository.this[0]
  id = "rsshub-compose"
}
