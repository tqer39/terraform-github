module "this" {
  source              = "../../../modules/repository"
  github_token        = var.github_token
  repository          = "Style-Bert-VITS2"
  owner               = "tqer39"
  default_branch      = "master"
  enable_owner_bypass = true # 標準 main 保護の所有者 bypass（pull_request モード）を保つ
  description         = "Style-Bert-VITS2: Text to Speech model"

  # このリポジトリには CI のワークフローがなく workflow-result が走らないため、
  # 標準 main 保護から必須ステータスチェックだけを外す。
  # 存在しないチェックを必須にすると PR をマージできない。ほかの保護は標準と同じにする。
  disable_default_main_protection = true # 下の branch_rulesets["main"] でカスタム定義するため

  # フォーク設定
  fork         = true
  source_owner = "litagin02"
  source_repo  = "Style-Bert-VITS2"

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
    "master" = {
      enforcement = "active"
      conditions = {
        ref_name = {
          include = ["~DEFAULT_BRANCH"]
          exclude = []
        }
      }
      rules = {
        pull_request = {
          dismiss_stale_reviews_on_push     = true
          require_code_owner_review         = false
          required_approving_review_count   = 1
          required_review_thread_resolution = true
        }
      }
    }
  }
}

# 標準 main 保護として作成済みの ruleset を、作り直さずに in-place で書き換える。
moved {
  from = module.this.github_repository_ruleset.default_main_protection[0]
  to   = module.this.github_repository_ruleset.this["main"]
}
