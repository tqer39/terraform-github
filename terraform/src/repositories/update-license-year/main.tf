module "this" {
  source         = "../../../modules/repository"
  github_token   = var.github_token
  repository     = "update-license-year"
  owner          = "tqer39"
  default_branch = "main"
  topics         = ["license"]
  description    = "Automatically update license year in repositories."

  # main に直接 commit し、一区切りで tag を打って GitHub Release で版を固定する運用のため、
  # 標準 main 保護（PR 必須 / workflow-result 必須）を外す。
  # 削除・force push の禁止と直線履歴は残す。直接 push に bypass は要らないため誰にも与えない。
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
      }
    }
  }
}

# 標準 main 保護として作成済みの ruleset を、作り直さずに in-place で書き換える。
moved {
  from = module.this.github_repository_ruleset.default_main_protection[0]
  to   = module.this.github_repository_ruleset.this["main"]
}

# 公開済みの版タグの付け替えと削除を禁止する。作成は制限しない。
# 利用側が @v2 のように参照する major tag はリリースのたびに付け替えるため、完全な版の tag だけを対象にする。
resource "github_repository_ruleset" "release_tags" {
  name        = "immutable-release-tags"
  repository  = "update-license-year"
  target      = "tag"
  enforcement = "active"
  conditions {
    ref_name {
      include = ["refs/tags/v*.*.*"]
      exclude = []
    }
  }
  rules {
    deletion = true
    update   = true
  }
  depends_on = [module.this]
}
