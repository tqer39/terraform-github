module "this" {
  source         = "../../../modules/repository"
  github_token   = var.github_token
  repository     = "discord-voice-message-transcription-bot"
  owner          = "tqer39"
  default_branch = "main"
  visibility     = "public"
  description    = "Discord voice message auto-transcription bot using OpenAI Whisper API, deployed on AWS Lambda"

  # 取り込み時の GitHub の設定を変えない。
  has_issues                  = true
  has_wiki                    = true
  has_projects                = true
  allow_auto_merge            = false
  allow_update_branch         = false
  allow_merge_commit          = true
  allow_squash_merge          = true
  allow_rebase_merge          = true
  squash_merge_commit_title   = "COMMIT_OR_PR_TITLE"
  squash_merge_commit_message = "COMMIT_MESSAGES"
  delete_branch_on_merge      = false

  secret_scanning                 = true
  secret_scanning_push_protection = true

  # 全 PR で成功する workflow-result がないため、標準 main 保護から必須ステータスチェックだけを外す。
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
  id = "discord-voice-message-transcription-bot"
}
