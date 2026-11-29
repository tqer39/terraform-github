module "this" {
  source       = "../../../modules/repository"
  github_token = var.github_token
  repository   = "smart-home"
  owner        = "tqer39"
  description  = "自宅スマートホーム（Home Assistant / Amazon Echo / Apple TV）の設計・機器情報・設定"
  visibility   = "private"

  # 文書だけのリポジトリで CI を置かず、Private の CI 時間も上限のため、
  # 標準 main 保護から必須ステータスチェック（workflow-result）だけを外す。
  # 存在しないチェックを必須にすると PR をマージできない。ほかの保護は標準と同じにする。
  enable_owner_bypass             = true # 標準 main 保護の所有者 bypass（pull_request モード）を保つ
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
        required_linear_history = true
        pull_request = {
          required_approving_review_count   = 0
          dismiss_stale_reviews_on_push     = true
          require_code_owner_review         = false
          required_review_thread_resolution = true
        }
      }
    }
  }
}

import {
  to = module.this.github_repository.this[0]
  id = "smart-home"
}

# 標準 main 保護として作成済みの ruleset を、作り直さずに in-place で書き換える。
moved {
  from = module.this.github_repository_ruleset.default_main_protection[0]
  to   = module.this.github_repository_ruleset.this["main"]
}
