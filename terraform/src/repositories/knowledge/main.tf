module "this" {
  source       = "../../../modules/repository"
  github_token = var.github_token
  repository   = "knowledge"
  owner        = "tqer39"
  description  = "調査結果・考え事・アイデアを、AI が再利用しやすい Markdown でためるリポジトリ"
  visibility   = "private"
}

import {
  to = module.this.github_repository.this[0]
  id = "knowledge"
}
