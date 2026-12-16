module "this" {
  source       = "../../../modules/repository"
  github_token = var.github_token
  repository   = "worklog"
  owner        = "tqer39"
  description  = "日々の業務の作業日報（日報・週報・月報・年報）"
  visibility   = "private"

  # 作業日報を main に直接 commit して push し、CI も置かないため、
  # 標準 main 保護（PR 必須 / workflow-result 必須）を外す。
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
  id = "worklog"
}
