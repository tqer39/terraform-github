module "this" {
  source         = "../../../modules/repository"
  github_token   = var.github_token
  repository     = "security-watch"
  owner          = "tqer39"
  default_branch = "main"
  visibility     = "private"
  description    = "自分の持ち物（brew・mise・リポジトリの依存）と脆弱性情報（vulnerability-catalog）を照合した結果と、人間向けのビュー（Private）"

  # まだ CI がないため、標準 main 保護から必須ステータスチェック（workflow-result）だけを外す。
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

# GitHub で作成したリポジトリを初回適用時に Terraform の state に取り込む。
import {
  to = module.this.github_repository.this[0]
  id = "security-watch"
}
