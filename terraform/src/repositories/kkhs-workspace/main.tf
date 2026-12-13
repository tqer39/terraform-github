module "this" {
  source              = "../../../modules/repository"
  github_token        = var.github_token
  repository          = "kkhs-workspace"
  owner               = "tqer39"
  default_branch      = "main"
  enable_owner_bypass = true # 標準 main 保護の所有者 bypass（pull_request モード）を保つ
  description         = "kkhs workspace repository"
  visibility          = "private"

  # このリポジトリには workflow-result ジョブがなく、すべての PR で走るのは prek.yml の prek ジョブ。
  # 存在しないチェックを必須にすると PR をマージできないため、必須チェックだけを prek に差し替える。
  # ほかの保護は標準と同じにする。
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
        required_status_checks = {
          strict = false
          required_checks = [
            { context = "prek" },
          ]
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
