# ディレクトリ名に隠しディレクトリ名（.github）を使うと CI の root 検出から外れるため、
# root は dot-github とし、リポジトリ名は .github のまま扱う。
module "this" {
  source         = "../../../modules/repository"
  github_token   = var.github_token
  repository     = ".github"
  owner          = "tqer39"
  default_branch = "main"
  description    = ".github Repository."

  # 取り込み時に GitHub 上の現在の設定を変えない値にする。
  has_wiki                    = true
  has_projects                = true
  allow_auto_merge            = false
  allow_update_branch         = false
  delete_branch_on_merge      = false
  squash_merge_commit_title   = "COMMIT_OR_PR_TITLE"
  squash_merge_commit_message = "COMMIT_MESSAGES"

  secret_scanning                 = true
  secret_scanning_push_protection = true

  # CI を持たないため、標準 main 保護から必須ステータスチェック（workflow-result）だけを外す。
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

# GitHub で作成済みのリポジトリを初回適用時に Terraform の state に取り込む。
import {
  to = module.this.github_repository.this[0]
  id = ".github"
}
