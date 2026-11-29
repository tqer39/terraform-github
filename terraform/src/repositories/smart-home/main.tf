module "this" {
  source       = "../../../modules/repository"
  github_token = var.github_token
  repository   = "smart-home"
  owner        = "tqer39"
  description  = "自宅スマートホーム（Home Assistant / Amazon Echo / Apple TV）の設計・機器情報・設定"
  visibility   = "private"
}

import {
  to = module.this.github_repository.this[0]
  id = "smart-home"
}
