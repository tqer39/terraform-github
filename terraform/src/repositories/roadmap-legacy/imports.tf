# roadmap から改名したリポジトリを、新しい state に取り込み直す。
# github_repository の state の ID はリポジトリ名なので、改名前の state（roadmap.tfstate）を使い続けると、
# 同じ名前で作る新しいリポジトリを読んでしまう。
import {
  to = module.this.github_repository.this[0]
  id = "roadmap-legacy"
}

import {
  to = module.this.github_branch_default.this
  id = "roadmap-legacy"
}

import {
  to = module.this.github_actions_repository_permissions.this[0]
  id = "roadmap-legacy"
}

import {
  to = module.this.github_repository_vulnerability_alerts.this[0]
  id = "roadmap-legacy"
}

import {
  to = module.this.github_repository_ruleset.this["main"]
  id = "roadmap-legacy:29345635"
}
