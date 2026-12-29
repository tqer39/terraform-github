module "this" {
  source       = "../../../modules/repository"
  github_token = var.github_token
  repository   = "learning"
  owner        = "tqer39"
  description  = "個人の学習記録"
  visibility   = "private"

  # 手元の道具が学習記録を main に直接 commit して push し、CI も置かないため、
  # 標準 main 保護（PR 必須 / workflow-result 必須 / linear history 必須）を外す。
  # force push と main の削除の禁止だけを残し、bypass は誰にも与えない。
  disable_default_main_protection = true # 下の branch_rulesets["main"] でカスタム定義するため
  branch_rulesets = {
    "main" = {
      enforcement = "active"
      conditions = {
        ref_name = {
          include = ["~DEFAULT_BRANCH"]
          exclude = []
        }
      }
      rules = {
        deletion                = true
        non_fast_forward        = true
        required_linear_history = false
      }
    }
  }
}

import {
  to = module.this.github_repository.this[0]
  id = "learning"
}
