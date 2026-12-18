module "this" {
  source              = "../../../modules/repository"
  github_token        = var.github_token
  repository          = "media-mix-viewer"
  owner               = "tqer39"
  default_branch      = "main"
  enable_owner_bypass = true
  visibility          = "public"
  description         = "Self-hosted viewer for manga, video and audio in one place"
}

# CI の App installation token は個人アカウントにリポジトリを作成できないため、先に作成したものを取り込む。
import {
  to = module.this.github_repository.this[0]
  id = "media-mix-viewer"
}
