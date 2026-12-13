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
  has_wiki                        = true
  has_projects                    = true
  allow_auto_merge                = false
  allow_update_branch             = false
  delete_branch_on_merge          = false
  squash_merge_commit_title       = "COMMIT_OR_PR_TITLE"
  squash_merge_commit_message     = "COMMIT_MESSAGES"
  vulnerability_alerts            = false
  disable_default_main_protection = true
}

# GitHub で作成済みのリポジトリを初回適用時に Terraform の state に取り込む。
import {
  to = module.this.github_repository.this[0]
  id = ".github"
}
