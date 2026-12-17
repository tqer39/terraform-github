module "this" {
  source       = "../../../modules/repository"
  github_token = var.github_token
  # 名前を data source から受け取り、repository ID の検査（identity.tf）に通るまで
  # module の plan と import に進めないようにする。
  repository     = data.github_repository.target.name
  owner          = "tqer39"
  default_branch = "main"
  visibility     = "public"
  description    = "自分の Cloudflare に立てて使う、人とエージェントのためのプロジェクト管理ツール"
  auto_init      = false

  secret_scanning                 = true
  secret_scanning_push_protection = true

  # CI を使わないため、標準 main 保護から必須ステータスチェック（workflow-result）だけを外す。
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
  id = "roadmap"
}
