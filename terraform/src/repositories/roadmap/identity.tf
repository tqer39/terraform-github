# 新しいリポジトリを作るまで、roadmap という名前は旧リポジトリ（改名後は roadmap-legacy）に解決される。
# そのまま apply すると旧リポジトリ（Private）を Public にするため、repository ID が違えば plan を失敗させる。
locals {
  # 新しく作成した Public の tqer39/roadmap の repository ID。
  expected_repository_id = 1502707306

  legacy_repository_id = 1493490776
}

data "github_repository" "target" {
  full_name = "tqer39/roadmap"

  lifecycle {
    postcondition {
      condition = (
        local.expected_repository_id != null &&
        local.expected_repository_id != local.legacy_repository_id &&
        self.repo_id == local.expected_repository_id
      )
      error_message = "tqer39/roadmap の repository ID（${coalesce(self.repo_id, 0)}）が、新しいリポジトリの ID（identity.tf の expected_repository_id）と一致しない。未設定か、旧リポジトリを指している。旧リポジトリを Public にしないため、ここで止める。"
    }
  }
}
